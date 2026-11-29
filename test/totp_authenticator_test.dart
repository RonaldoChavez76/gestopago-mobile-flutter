import 'dart:convert';

import 'package:decimo_cuatri/core/network/api_client.dart';
import 'package:decimo_cuatri/core/storage/secure_session_storage.dart';
import 'package:decimo_cuatri/models/auth_models.dart';
import 'package:decimo_cuatri/screens/profile_screen.dart';
import 'package:decimo_cuatri/screens/two_factor_screen.dart';
import 'package:decimo_cuatri/services/auth_service.dart';
import 'package:decimo_cuatri/state/session_controller.dart';
import 'package:decimo_cuatri/theme/app_theme.dart';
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
    'rfc': 'LOGA960512AB1',
    'sexo': 'FEMENINO',
    'nacionalidad': 'Mexicana',
    'estadoCivil': 'Soltera',
    'correo': 'ana.lopez@correo.com',
    'telefonoMovil': '5512345678',
    'telefonoAlternativo': '',
    'ocupacion': 'Ingeniera',
    'empresa': 'Tech MX',
    'ingresoMensual': '25000.00',
    'activo': true,
    'domicilio': {
      'calle': 'Av. Insurgentes Sur',
      'numeroExterior': '450',
      'numeroInterior': '2B',
      'colonia': 'Del Valle',
      'municipio': 'Benito Juárez',
      'estado': 'Ciudad de México',
      'codigoPostal': '03100',
      'pais': 'México',
    },
  };
}

void main() {
  testWidgets(
    'ProfileScreen permite configurar QR, activar con 6 digitos y desactivar Google Authenticator',
    (tester) async {
      var habilitado = false;
      const qrBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/clientes/consulta')) {
          return http.Response.bytes(
            utf8.encode(jsonEncode({'success': true, 'data': _perfilMock()})),
            200,
          );
        }
        if (path.endsWith('/auth/totp/estado')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {'habilitado': habilitado, 'correo': 'ana.lopez@correo.com'},
              }),
            ),
            200,
          );
        }
        if (path.endsWith('/auth/totp/configurar')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {
                  'secretoManual': 'JBSWY3DPEHPK3PXP',
                  'otpauthUri':
                      'otpauth://totp/GestoPago%20Digital:ana.lopez@correo.com?secret=JBSWY3DPEHPK3PXP',
                  'qrDataUri': 'data:image/png;base64,$qrBase64',
                  'emisor': 'GestoPago Digital',
                  'cuenta': 'ana.lopez@correo.com',
                },
              }),
            ),
            200,
          );
        }
        if (path.endsWith('/auth/totp/activar')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['codigo'], '654321');
          habilitado = true;
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {'habilitado': true, 'correo': 'ana.lopez@correo.com'},
              }),
            ),
            200,
          );
        }
        if (path.endsWith('/auth/totp/desactivar')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['password'], 'Segura2026!');
          habilitado = false;
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {'habilitado': false, 'correo': 'ana.lopez@correo.com'},
              }),
            ),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final storage = SecureSessionStorage();
      storage.guardarSesion(
        UserSession.fromJson({
          'accessToken': 'jwt-movil-totp',
          'tokenType': 'Bearer',
          'expiresIn': 900,
          'plataforma': 'MOVIL',
          'rol': 'CLIENTE',
          'usuarioId': 15,
          'clienteId': 7,
          'nombreCliente': 'Ana María López García',
          'correo': 'ana.lopez@correo.com',
          'numeroCuenta': '4229215075268914',
          'saldoCuenta': 2480.0,
        }),
      );
      final apiClient = ApiClient(sessionStorage: storage, httpClient: mockHttp);
      final controller = SessionController(
        storage: storage,
        authService: AuthService(apiClient: apiClient),
        apiClient: apiClient,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: ProfileScreen(sessionController: controller)),
        ),
      );
      await tester.pumpAndSettle();

      final btnConfigurar = find.text('Configurar Google Authenticator');
      await tester.ensureVisible(btnConfigurar);
      await tester.tap(btnConfigurar);
      await tester.pumpAndSettle();

      expect(find.text('JBSWY3DPEHPK3PXP'), findsOneWidget);
      expect(find.byType(Image), findsWidgets);

      final campoCodigo = find.widgetWithText(TextField, 'Código de 6 dígitos *');
      await tester.ensureVisible(campoCodigo);
      await tester.enterText(campoCodigo, '654321');
      await tester.pump();

      final btnActivar = find.text('Confirmar y activar');
      await tester.ensureVisible(btnActivar);
      await tester.tap(btnActivar);
      await tester.pumpAndSettle();

      expect(
        find.text('Google Authenticator activado correctamente. Ya puedes elegirlo al iniciar sesión.'),
        findsOneWidget,
      );
      expect(find.text('Activo'), findsOneWidget);

      final campoPass = find.widgetWithText(TextField, 'Contraseña actual para desvincular *');
      await tester.ensureVisible(campoPass);
      await tester.enterText(campoPass, 'Segura2026!');
      await tester.pump();

      final btnDesactivar = find.text('Desactivar Google Authenticator');
      await tester.ensureVisible(btnDesactivar);
      await tester.tap(btnDesactivar);
      await tester.pumpAndSettle();

      expect(
        find.text('Google Authenticator desactivado. Seguirá disponible el código OTP por correo.'),
        findsOneWidget,
      );
      expect(find.text('No vinculado'), findsOneWidget);
    },
  );

  testWidgets(
    'TwoFactorScreen muestra selector Authenticator y Correo OTP y envia el metodo elegido',
    (tester) async {
      final solicitudes = <Map<String, dynamic>>[];
      final verificaciones = <Map<String, dynamic>>[];

      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/auth/login/2fa/solicitar')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          solicitudes.add(body);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {
                  'requiere2FA': true,
                  'correo': 'ana.lopez@correo.com',
                  'numeroCuenta': '4229215075268914',
                  'plataforma': 'MOVIL',
                  'expiraEnSegundos': 300,
                  'correoEnviado': true,
                  'correoDestinoEnmascarado': 'an***z@correo.com',
                  'metodosDisponibles': ['TOTP', 'EMAIL'],
                  'metodoRecomendado': 'EMAIL',
                  'totpHabilitado': true,
                },
              }),
            ),
            200,
          );
        }
        if (path.endsWith('/auth/login/2fa/verificar')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          verificaciones.add(body);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {
                  'accessToken': 'jwt-movil-doble-metodo',
                  'tokenType': 'Bearer',
                  'expiresIn': 900,
                  'sessionId': 'sess-movil-totp',
                  'plataforma': 'MOVIL',
                  'rol': 'CLIENTE',
                  'cuentaActiva': true,
                  'usuarioId': 15,
                  'clienteId': 7,
                  'nombreCliente': 'Ana María López García',
                  'correo': 'ana.lopez@correo.com',
                  'numeroCuenta': '4229215075268914',
                  'saldoCuenta': 2480.0,
                },
              }),
            ),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final storage = SecureSessionStorage();
      final apiClient = ApiClient(sessionStorage: storage, httpClient: mockHttp);
      final controller = SessionController(
        storage: storage,
        authService: AuthService(apiClient: apiClient),
        apiClient: apiClient,
      );

      final challengeInicial = Login2faChallenge.fromJson({
        'requiere2FA': true,
        'correo': 'ana.lopez@correo.com',
        'numeroCuenta': '4229215075268914',
        'plataforma': 'MOVIL',
        'expiraEnSegundos': 300,
        'correoEnviado': false,
        'metodosDisponibles': ['TOTP', 'EMAIL'],
        'metodoRecomendado': 'TOTP',
        'totpHabilitado': true,
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: TwoFactorScreen(
            sessionController: controller,
            challenge: challengeInicial,
            correo: 'ana.lopez@correo.com',
            password: 'Segura2026!',
            plataforma: 'MOVIL',
            forzarCierreSesion: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Google Authenticator (TOTP)'), findsOneWidget);
      expect(find.text('Authenticator'), findsOneWidget);
      expect(find.text('Correo OTP'), findsOneWidget);

      await tester.tap(find.text('Correo OTP'));
      await tester.pumpAndSettle();

      final btnEnviarCorreo = find.text('Enviar código al correo');
      await tester.ensureVisible(btnEnviarCorreo);
      await tester.tap(btnEnviarCorreo);
      await tester.pumpAndSettle();

      expect(solicitudes.any((s) => s['metodoPreferido'] == 'EMAIL'), isTrue);
      expect(find.text('Nuevo código OTP enviado a an***z@correo.com.'), findsOneWidget);

      final segAuthenticator = find.text('Authenticator');
      await tester.ensureVisible(segAuthenticator);
      await tester.tap(segAuthenticator);
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextFormField, 'Código de 6 dígitos'), '778899');
      await tester.pump();

      final btnConfirmar = find.text('Confirmar y Acceder');
      await tester.ensureVisible(btnConfirmar);
      await tester.tap(btnConfirmar);
      await tester.pumpAndSettle();

      expect(verificaciones.length, 1);
      expect(verificaciones.first['metodo2FA'], 'TOTP');
      expect(verificaciones.first['codigo2FA'], '778899');
    },
  );
}
