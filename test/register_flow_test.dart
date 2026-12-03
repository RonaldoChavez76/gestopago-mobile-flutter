import 'dart:convert';

import 'package:decimo_cuatri/core/network/api_client.dart';
import 'package:decimo_cuatri/core/storage/secure_session_storage.dart';
import 'package:decimo_cuatri/screens/login_screen.dart';
import 'package:decimo_cuatri/state/session_controller.dart';
import 'package:decimo_cuatri/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('Registro en 4 pasos con catálogos envia POST /clientes y vuelve a Login', (tester) async {
    Map<String, dynamic>? payloadEnviado;

    final mockHttp = MockClient((request) async {
      if (request.url.path.endsWith('/catalogos/correo-disponible') && request.method == 'GET') {
        final correoQuery = request.url.queryParameters['correo'] ?? '';
        final ocupado = correoQuery == 'ocupado@correo.com';
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'success': true,
              'message': ocupado
                  ? 'Este correo electrónico ya está registrado en GestoPago.'
                  : 'Correo electrónico disponible.',
              'data': {
                'correo': correoQuery,
                'disponible': !ocupado,
                'mensaje': ocupado
                    ? 'Este correo electrónico ya está registrado en GestoPago.'
                    : 'Correo electrónico disponible.',
              },
            }),
          ),
          200,
        );
      }
      if (request.url.path.endsWith('/catalogos/codigo-postal/37600') && request.method == 'GET') {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'success': true,
              'message': 'Código postal consultado correctamente.',
              'data': {
                'codigoPostal': '37600',
                'encontrado': true,
                'pais': 'México',
                'estado': 'Guanajuato',
                'municipioSugerido': 'San Felipe',
                'municipiosEstado': ['San Felipe', 'León', 'Guanajuato'],
                'colonias': ['San Felipe', 'La Conchita'],
              },
            }),
          ),
          200,
        );
      }
      if (request.url.path.endsWith('/clientes') && request.method == 'POST') {
        payloadEnviado = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'success': true,
              'message': 'Cliente registrado correctamente.',
              'data': {
                'clienteId': 25,
                'usuarioId': 30,
                'cuentaId': 40,
                'numeroCuenta': '9941467045485999',
                'correo': 'carlos.registro@correo.com',
              },
            }),
          ),
          201,
        );
      }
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

    final btnRegistro = find.text('¿No tienes cuenta? Regístrate aquí');
    await tester.ensureVisible(btnRegistro);
    await tester.tap(btnRegistro);
    await tester.pumpAndSettle();

    expect(find.text('Paso 1 de 4'), findsOneWidget);

    Future<void> escribir(String label, String valor) async {
      final campo = find.widgetWithText(TextField, label);
      await tester.ensureVisible(campo);
      await tester.pumpAndSettle();
      await tester.enterText(campo, valor);
      await tester.pumpAndSettle();
    }

    Future<void> avanzar() async {
      final btnSiguiente = find.text('Siguiente');
      await tester.ensureVisible(btnSiguiente);
      await tester.pumpAndSettle();
      await tester.tap(btnSiguiente);
      await tester.pumpAndSettle();
    }

    await escribir('Primer nombre *', 'Carlos');
    await escribir('Apellido paterno *', 'Ramirez');
    await escribir('Apellido materno *', 'Soto');
    await escribir('Fecha de nacimiento (AAAA-MM-DD) *', '2000-01-15');
    await escribir('CURP (18 caracteres) *', 'RASO000115HDFRRL01');
    await escribir('RFC (12-13 caracteres) *', 'RASO000115AB1');
    await avanzar();

    expect(find.text('Paso 2 de 4'), findsOneWidget);
    await escribir('Código postal (5 dígitos) *', '37600');
    expect(find.text('Guanajuato'), findsWidgets);
    expect(find.text('San Felipe'), findsWidgets);

    await escribir('Calle *', 'Av. Reforma');
    await escribir('Número exterior *', '120');
    await avanzar();

    expect(find.text('Paso 3 de 4'), findsOneWidget);
    await escribir('Correo electrónico *', 'ocupado@correo.com');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Este correo electrónico ya está registrado en GestoPago.'), findsOneWidget);

    await escribir('Correo electrónico *', 'carlos.registro@correo.com');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await escribir('Teléfono móvil (10 dígitos) *', '5512345678');

    final dropdownOcupacion = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(dropdownOcupacion);
    await tester.tap(dropdownOcupacion);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ingeniero en sistemas / Tecnología').last);
    await tester.pumpAndSettle();

    await escribir('Empresa *', 'Tech MX');

    final dropdownIngreso = find.widgetWithText(
      DropdownButtonFormField<String>,
      'Ingreso mensual (MXN) *',
    );
    await tester.ensureVisible(dropdownIngreso);
    await tester.tap(dropdownIngreso);
    await tester.pumpAndSettle();
    await tester.tap(find.text('\$15,001 a \$25,000 MXN').last);
    await tester.pumpAndSettle();

    await avanzar();

    expect(find.text('Paso 4 de 4'), findsOneWidget);
    await escribir('Contraseña *', 'Segura2026!');
    await escribir('Confirmar contraseña *', 'Segura2026!');

    final btnEnviar = find.text('Registrar Cuenta');
    await tester.ensureVisible(btnEnviar);
    await tester.pumpAndSettle();
    await tester.tap(btnEnviar);
    await tester.pumpAndSettle();

    expect(find.text('¡Cuenta Registrada!'), findsOneWidget);
    expect(find.text('9941467045485999'), findsOneWidget);
    expect(payloadEnviado, isNotNull);
    expect(payloadEnviado!['curp'], 'RASO000115HDFRRL01');
    expect(payloadEnviado!['ocupacion'], 'Ingeniero en sistemas / Tecnología');
    expect(payloadEnviado!['ingresoMensual'], 20000.0);
    final dom = payloadEnviado!['domicilio'] as Map<String, dynamic>;
    expect(dom['codigoPostal'], '37600');
    expect(dom['estado'], 'Guanajuato');
    expect(dom['municipio'], 'San Felipe');

    await tester.tap(find.text('Ir a Iniciar Sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido a GestoPago'), findsOneWidget);
    expect(find.text('carlos.registro@correo.com'), findsOneWidget);
    expect(find.textContaining('9941467045485999'), findsOneWidget);
  });
}
