import 'dart:convert';

import 'package:decimo_cuatri/core/network/api_client.dart';
import 'package:decimo_cuatri/core/storage/secure_session_storage.dart';
import 'package:decimo_cuatri/models/auth_models.dart';
import 'package:decimo_cuatri/models/product_models.dart';
import 'package:decimo_cuatri/models/transaction_models.dart';
import 'package:decimo_cuatri/screens/executive_screen.dart';
import 'package:decimo_cuatri/screens/login_screen.dart';
import 'package:decimo_cuatri/screens/profile_screen.dart';
import 'package:decimo_cuatri/screens/purchase_screen.dart';
import 'package:decimo_cuatri/screens/register_screen.dart';
import 'package:decimo_cuatri/services/auth_service.dart';
import 'package:decimo_cuatri/state/session_controller.dart';
import 'package:decimo_cuatri/theme/app_theme.dart';
import 'package:decimo_cuatri/utils/input_formatters.dart';
import 'package:decimo_cuatri/widgets/product_logo_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _perfilMock() {
  return {
    'id': 7,
    'primerNombre': 'Ana',
    'segundoNombre': 'María',
    'apellidoPaterno': 'López',
    'apellidoMaterno': 'García',
    'fechaNacimiento': '1996-05-12',
    'curp': 'LOGA960512MDFRRL09',
    'rfc': 'LOGA960512ABC',
    'sexo': 'FEMENINO',
    'nacionalidad': 'Mexicana',
    'estadoCivil': 'Soltera',
    'correo': 'ana.lopez@correo.com',
    'telefonoMovil': '5511223344',
    'telefonoAlternativo': '',
    'ocupacion': 'Ingeniera',
    'empresa': 'Tech MX',
    'ingresoMensual': 25000.0,
    'activo': true,
    'domicilio': {
      'calle': 'Av. Reforma',
      'numeroExterior': '100',
      'numeroInterior': '4B',
      'colonia': 'Centro',
      'municipio': 'Cuauhtémoc',
      'estado': 'Ciudad de México',
      'codigoPostal': '06000',
      'pais': 'México',
    },
  };
}

SessionController _crearController(String rol, http.Client mockHttp) {
  final storage = SecureSessionStorage();
  storage.guardarSesion(
    UserSession.fromJson({
      'accessToken': 'jwt-movil-val',
      'tokenType': 'Bearer',
      'expiresIn': 900,
      'plataforma': 'MOVIL',
      'rol': rol,
      'usuarioId': 15,
      'clienteId': 7,
      'nombreCliente': 'Ana María López García',
      'correo': 'ana.lopez@correo.com',
      'numeroCuenta': '9941467045485002',
      'saldoCuenta': 2480.0,
    }),
  );
  final apiClient = ApiClient(sessionStorage: storage, httpClient: mockHttp);
  return SessionController(
    storage: storage,
    authService: AuthService(apiClient: apiClient),
    apiClient: apiClient,
  );
}

void main() {
  setUp(() {
    ProductLogoAvatar.limpiarCacheLogosFallidos();
  });

  testWidgets(
    'Enriquece marcas del catálogo, evita URLs 404 falsas y renderiza insignias de marca',
    (tester) async {
      final recargaAtt = CatalogProduct.fromJson({
        'idProducto': 577,
        'name': 'Recarga \$10',
        'price': 10,
        'active': true,
      });
      expect(recargaAtt.servicio, 'AT&T');
      expect(recargaAtt.idServicio, 108);
      expect(
        recargaAtt.logoUrl,
        'https://gestopago.portalventas.net/sistema/images/gestopago/servicios/108.png',
      );

      final appStore = CatalogProduct.fromJson({
        'idProducto': 12727,
        'idServicio': 12727,
        'name': 'Tarjeta Regalo \$1000',
        'price': 1000,
        'active': true,
      });
      expect(appStore.servicio, 'App Store');
      expect(appStore.logoUrl, isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: ProductLogoAvatar(producto: appStore, size: 48),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('APP'), findsOneWidget);
      expect(find.text('STORE'), findsOneWidget);
    },
  );

  testWidgets(
    'Traduce códigos ambiguos de rechazo GestoPago (55 Origen Valido y 44 Servicio no asignado)',
    (tester) async {
      final rechazo55 = PurchaseTransactionResult.fromJson({
        'upc': 'TX1A20AD7B7784E',
        'tipoOperacion': 'RECARGA',
        'idProducto': 577,
        'idServicio': 577,
        'nombreProducto': 'Recarga \$10',
        'exitoso': false,
        'estado': 'RECHAZADA',
        'codigo': '55',
        'mensaje': 'Origen Valido',
        'numAutorizacion': '-1',
        'monto': 10.0,
        'telefono': '5512345678',
        'numeroCuenta': '9941467045485002',
        'nuevoSaldoCuenta': 2480.0,
        'fechaRegistro': '2026-11-23T17:57:20',
      });

      expect(rechazo55.motivoRechazo, isNotNull);
      expect(rechazo55.motivoRechazo, contains('lista blanca del distribuidor GestoPago'));
      expect(rechazo55.motivoRechazo, contains('No se realizó ningún cargo'));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PurchaseResultReceiptCard(
                resultado: rechazo55,
                onNuevaOperacion: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Compra Rechazada'), findsOneWidget);
      expect(find.text('Motivo específico del rechazo'), findsOneWidget);
      expect(find.textContaining('lista blanca del distribuidor GestoPago'), findsOneWidget);

      final rechazo44 = PurchaseTransactionResult.fromJson({
        'upc': 'TX1A2063B1A748B',
        'tipoOperacion': 'SERVICIO',
        'idProducto': 12727,
        'idServicio': 12727,
        'nombreProducto': 'Tarjeta Regalo \$1000',
        'exitoso': false,
        'estado': 'RECHAZADA',
        'codigo': '44',
        'mensaje': 'Servicio no asignado',
        'monto': 1000.0,
      });
      expect(rechazo44.motivoRechazo, contains('Servicio no asignado al distribuidor'));
    },
  );

  testWidgets(
    'Muestra validaciones en vivo solo en el campo activo en 360px, conserva errores y bloquea envíos',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var totalPeticiones = 0;
      final mockHttp = MockClient((request) async {
        totalPeticiones++;
        return http.Response('{}', 404);
      });
      final storage = SecureSessionStorage();
      final apiClient = ApiClient(sessionStorage: storage, httpClient: mockHttp);
      final controller = SessionController(storage: storage, apiClient: apiClient);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: LoginScreen(sessionController: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.textContaining('Falta: ingresa tu correo electrónico sin espacios'),
        findsNothing,
      );
      expect(
        find.textContaining('Falta: ingresa tu contraseña de acceso'),
        findsNothing,
      );

      final correoField = find.widgetWithText(TextFormField, 'Correo electrónico');
      await tester.tap(correoField);
      await tester.pump();
      expect(
        find.textContaining('Falta: ingresa tu correo electrónico sin espacios'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Falta: ingresa tu contraseña de acceso'),
        findsNothing,
      );

      await tester.enterText(correoField, 'mal');
      await tester.tap(find.widgetWithText(TextFormField, 'Contraseña'));
      await tester.pump();
      expect(find.textContaining('Formato de correo inválido'), findsOneWidget);

      await tester.enterText(correoField, '');
      final btnLogin = find.text('Iniciar Sesión con 2FA');
      await tester.ensureVisible(btnLogin);
      await tester.tap(btnLogin);
      await tester.pumpAndSettle();
      expect(totalPeticiones, 0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: RegisterScreen(
            clienteService: null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Paso 1 de 4'), findsOneWidget);
      expect(find.textContaining('Falta:'), findsNothing);

      final nombreReg = find.widgetWithText(TextField, 'Primer nombre *');
      await tester.tap(nombreReg);
      await tester.pump();
      expect(find.textContaining('Falta: 2 a 50 letras (sin números)'), findsOneWidget);

      await tester.enterText(nombreReg, 'A');
      await tester.tap(find.widgetWithText(TextField, 'Apellido paterno *'));
      await tester.pump();
      expect(find.textContaining('entre 2 y 50 caracteres'), findsOneWidget);

      final controllerCliente = _crearController('CLIENTE', mockHttp);
      final prod = CatalogProduct.fromJson({
        'idProducto': 582,
        'idServicio': 133,
        'producto': 'Recarga Telcel \$50',
        'servicio': 'Telcel',
        'tipoFront': '1',
        'precio': 50.0,
        'active': true,
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: PurchaseScreen(
            producto: prod,
            sessionController: controllerCliente,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cuentaFinder = find.widgetWithText(TextField, 'Cuenta bancaria de cargo');
      final cuentaWidget = tester.widget<TextField>(cuentaFinder);
      expect(cuentaWidget.readOnly, isTrue);
      await tester.tap(cuentaFinder);
      await tester.pump();
      expect(find.text('Cuenta vinculada a tu sesión (solo lectura)'), findsOneWidget);

      await tester.enterText(cuentaFinder, '1234');
      await tester.pump();
      expect(cuentaWidget.controller?.text, '9941467045485002');

      final montoFinder = find.widgetWithText(TextField, 'Importe de la operación (MXN)');
      final montoWidget = tester.widget<TextField>(montoFinder);
      expect(montoWidget.readOnly, isTrue);
      expect(montoWidget.controller?.text, '50.00');
      await tester.enterText(montoFinder, '5000');
      await tester.pump();
      expect(montoWidget.controller?.text, '50.00');

      final btnOtp = find.text('Generar OTP');
      await tester.ensureVisible(btnOtp);
      await tester.tap(btnOtp);
      await tester.pumpAndSettle();
      expect(totalPeticiones, 0);
    },
  );

  testWidgets(
    'Bloquea scripts maliciosos silenciosamente dejando los campos vacíos y permite datos válidos',
    (tester) async {
      final mockHttp = MockClient((request) async => http.Response('{}', 404));
      final controller = _crearController('CLIENTE', mockHttp);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: LoginScreen(sessionController: controller),
        ),
      );
      await tester.pumpAndSettle();

      final correoFinder = find.widgetWithText(TextFormField, 'Correo electrónico');
      final passFinder = find.widgetWithText(TextFormField, 'Contraseña');

      await tester.enterText(correoFinder, '<script>alert(1)</script>');
      await tester.pump();
      expect(tester.widget<TextFormField>(correoFinder).controller?.text, '');

      await tester.enterText(correoFinder, '<img src=x onerror=alert(1)>');
      await tester.pump();
      expect(tester.widget<TextFormField>(correoFinder).controller?.text, '');

      await tester.enterText(passFinder, "'; DROP TABLE usuarios; --");
      await tester.pump();
      expect(tester.widget<TextFormField>(passFinder).controller?.text, '');

      await tester.enterText(correoFinder, 'ana.lopez@correo.com');
      await tester.enterText(passFinder, 'Segura2026!');
      await tester.pump();
      expect(tester.widget<TextFormField>(correoFinder).controller?.text, 'ana.lopez@correo.com');
      expect(tester.widget<TextFormField>(passFinder).controller?.text, 'Segura2026!');

      expect(AntiScriptInputFormatter.contieneScriptMalicioso('javascript:alert(1)'), isTrue);
      expect(AntiScriptInputFormatter.contieneScriptMalicioso('Ana María López'), isFalse);
    },
  );

  testWidgets(
    'Evita peticiones innecesarias al guardar perfil sin cambios y al repetir consultas ejecutivas',
    (tester) async {
      var putActualizarCount = 0;
      var postUsuarioCount = 0;
      var postUpcCount = 0;

      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/clientes/consulta')) {
          return http.Response.bytes(
            utf8.encode(jsonEncode({'success': true, 'data': _perfilMock()})),
            200,
          );
        }
        if (path.endsWith('/clientes/actualizar') && request.method == 'PUT') {
          putActualizarCount++;
          return http.Response.bytes(
            utf8.encode(jsonEncode({'success': true, 'data': _perfilMock()})),
            200,
          );
        }
        if (path.endsWith('/clientes/busqueda')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {
                  'content': [_perfilMock()],
                  'page': 0,
                  'size': 10,
                  'totalElements': 1,
                  'totalPages': 1,
                  'first': true,
                  'last': true,
                },
              }),
            ),
            200,
          );
        }
        if (path.endsWith('/usuarios/consulta')) {
          postUsuarioCount++;
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 22,
                  'clienteId': 7,
                  'correo': 'ana.lopez@correo.com',
                  'activo': true,
                },
              }),
            ),
            200,
          );
        }
        if (path.contains('/transacciones/detalle')) {
          postUpcCount++;
          return http.Response('{}', 200);
        }
        return http.Response('{}', 404);
      });

      final controller = _crearController('EJECUTIVO', mockHttp);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: ProfileScreen(sessionController: controller)),
        ),
      );
      await tester.pumpAndSettle();

      final btnGuardar = find.text('Guardar Cambios de Perfil');
      await tester.ensureVisible(btnGuardar);
      await tester.tap(btnGuardar);
      await tester.pumpAndSettle();

      expect(putActualizarCount, 0);
      expect(
        find.text('No realizaste ningún cambio en tus datos actuales.'),
        findsOneWidget,
      );
      expect(find.textContaining('petición innecesaria'), findsNothing);
      final dropdownSexo = tester.widget<DropdownButtonFormField<String>>(
        find.byType(DropdownButtonFormField<String>),
      );
      expect(dropdownSexo, isNotNull);
      expect(find.text('OTRO'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: ExecutiveScreen(sessionController: controller)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Usuarios'));
      await tester.pumpAndSettle();

      final btnUpc = find.text('Consultar detalle UPC');
      await tester.ensureVisible(btnUpc);
      await tester.tap(btnUpc);
      await tester.pumpAndSettle();
      expect(postUpcCount, 0);

      await tester.enterText(find.widgetWithText(TextField, 'ID de usuario *'), '22');
      await tester.pump();
      final btnUsr = find.text('Consultar usuario');
      await tester.ensureVisible(btnUsr);
      await tester.pumpAndSettle();
      await tester.tap(btnUsr);
      await tester.pumpAndSettle();
      expect(postUsuarioCount, 1);

      await tester.ensureVisible(btnUsr);
      await tester.pumpAndSettle();
      await tester.tap(btnUsr);
      await tester.pumpAndSettle();
      expect(postUsuarioCount, 1);
      expect(
        find.textContaining('El expediente del usuario #22 ya está cargado en pantalla'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Sincroniza ocultar saldo entre tarjeta y compra y bloquea Generar OTP si no hay saldo suficiente',
    (tester) async {
      var llamadasHttp = 0;
      final mockHttp = MockClient((request) async {
        llamadasHttp++;
        return http.Response('{}', 404);
      });

      final storage = SecureSessionStorage();
      storage.guardarSesion(
        UserSession.fromJson({
          'accessToken': 'jwt-movil-saldo-0',
          'tokenType': 'Bearer',
          'expiresIn': 900,
          'plataforma': 'MOVIL',
          'rol': 'CLIENTE',
          'usuarioId': 15,
          'clienteId': 7,
          'nombreCliente': 'Ana María López García',
          'correo': 'ana.lopez@correo.com',
          'numeroCuenta': '9941467045485002',
          'saldoCuenta': 0.0,
        }),
      );
      final apiClient = ApiClient(sessionStorage: storage, httpClient: mockHttp);
      final controller = SessionController(
        storage: storage,
        authService: AuthService(apiClient: apiClient),
        apiClient: apiClient,
      );

      final producto = CatalogProduct.fromJson({
        'idProducto': 582,
        'idServicio': 133,
        'producto': 'Recarga Telcel \$50',
        'servicio': 'Telcel',
        'tipoFront': '1',
        'precio': 50.0,
        'active': true,
      });

      controller.alternarSaldoOculto();
      expect(controller.saldoOculto, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: PurchaseScreen(
            producto: producto,
            sessionController: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Saldo disponible: \$ •••••• MXN'), findsOneWidget);
      expect(
        find.text('Saldo insuficiente para esta compra; no es posible solicitar el código OTP.'),
        findsOneWidget,
      );

      final btnOtp = find.text('Generar OTP');
      await tester.ensureVisible(btnOtp);
      await tester.tap(btnOtp);
      await tester.pumpAndSettle();

      expect(llamadasHttp, 0);
      expect(
        find.text('No cuentas con saldo suficiente (\$0.00 MXN disponibles) para realizar esta compra.'),
        findsOneWidget,
      );
    },
  );
}
