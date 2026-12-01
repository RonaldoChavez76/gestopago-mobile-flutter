import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_client.dart';
import '../models/auth_models.dart';
import '../state/session_controller.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/live_validation_widgets.dart';
import 'home_shell_screen.dart';

class TwoFactorScreen extends StatefulWidget {
  const TwoFactorScreen({
    required this.sessionController,
    required this.challenge,
    required this.correo,
    required this.password,
    required this.plataforma,
    required this.forzarCierreSesion,
    super.key,
  });

  final SessionController sessionController;
  final Login2faChallenge challenge;
  final String correo;
  final String password;
  final String plataforma;
  final bool forzarCierreSesion;

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  late Login2faChallenge _currentChallenge;
  late String _metodoActivo;
  late int _segundosRestantes;
  Timer? _timer;
  bool _envioEnCurso = false;
  bool _otpEnfocado = false;
  String? _errorMensaje;

  @override
  void initState() {
    super.initState();
    _currentChallenge = widget.challenge;
    _metodoActivo = _resolverMetodoInicial(_currentChallenge);
    _segundosRestantes = _currentChallenge.expiraEnSegundos;
    _iniciarTemporizador();
  }

  String _resolverMetodoInicial(Login2faChallenge challenge) {
    final rec = challenge.metodoRecomendado.toUpperCase();
    if (rec == 'TOTP' || (challenge.totpHabilitado && rec != 'EMAIL')) {
      return 'TOTP';
    }
    return 'EMAIL';
  }

  bool get _soportaTotp =>
      _currentChallenge.totpHabilitado ||
      _currentChallenge.metodosDisponibles.contains('TOTP');

  bool get _correoYaSolicitado =>
      _currentChallenge.correoEnviado == true ||
      _currentChallenge.codigoOtp.isNotEmpty;

  void _iniciarTemporizador() {
    _timer?.cancel();
    if (_metodoActivo != 'EMAIL' || !_correoYaSolicitado) {
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_segundosRestantes <= 0) {
        timer.cancel();
      } else {
        setState(() {
          _segundosRestantes--;
        });
      }
    });
  }

  void _cambiarMetodo(String nuevoMetodo) {
    if (nuevoMetodo == _metodoActivo) return;
    setState(() {
      _metodoActivo = nuevoMetodo;
      _otpController.clear();
      _errorMensaje = null;
    });
    _iniciarTemporizador();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  String _formatearTiempo(int totalSegundos) {
    final min = (totalSegundos ~/ 60).toString().padLeft(2, '0');
    final seg = (totalSegundos % 60).toString().padLeft(2, '0');
    return '$min:$seg';
  }

  Future<void> _reenviarCodigo({String? metodoPreferido}) async {
    if (_envioEnCurso || widget.sessionController.cargando) return;
    _envioEnCurso = true;
    setState(() => _errorMensaje = null);
    try {
      final nuevoReto = await widget.sessionController.iniciarPreLogin(
        correo: widget.correo,
        password: widget.password,
        plataforma: widget.plataforma,
        forzarCierreSesion: true,
        metodoPreferido: metodoPreferido ?? 'EMAIL',
      );
      if (!mounted) return;
      setState(() {
        _currentChallenge = nuevoReto;
        _metodoActivo = 'EMAIL';
        _segundosRestantes = nuevoReto.expiraEnSegundos;
      });
      _iniciarTemporizador();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nuevoReto.correoEnviado == true
                ? 'Nuevo código OTP enviado a ${nuevoReto.correoDestinoEnmascarado ?? nuevoReto.correo}.'
                : 'Nuevo código OTP de 6 dígitos generado en el servidor.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMensaje = e.message);
    } finally {
      _envioEnCurso = false;
    }
  }

  Future<void> _verificarCodigo() async {
    if (_envioEnCurso || widget.sessionController.cargando) {
      return;
    }
    if (_metodoActivo == 'EMAIL' && (!_correoYaSolicitado || _segundosRestantes <= 0)) {
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _envioEnCurso = true;
    setState(() => _errorMensaje = null);

    try {
      await widget.sessionController.completarLoginCon2FA(
        correo: widget.correo,
        password: widget.password,
        codigo2FA: _otpController.text.trim(),
        plataforma: widget.plataforma,
        forzarCierreSesion: widget.forzarCierreSesion,
        metodo2FA: _metodoActivo,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => HomeShellScreen(sessionController: widget.sessionController),
        ),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMensaje = e.message);
    } finally {
      _envioEnCurso = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cargando = widget.sessionController.cargando;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificación de Doble Factor (2FA)'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: colorScheme.primaryContainer,
                          child: Icon(
                            Icons.verified_user_outlined,
                            size: 36,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          _metodoActivo == 'TOTP'
                              ? 'Google Authenticator (TOTP)'
                              : 'Código de Seguridad (OTP)',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _metodoActivo == 'TOTP'
                              ? 'Ingresa el código temporal de 6 dígitos de tu app Google Authenticator para activar tu sesión única en ${widget.plataforma}.'
                              : 'Ingresa el código temporal de 6 dígitos validado por el servidor para activar tu sesión única en ${widget.plataforma}.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 18),
                        if (_soportaTotp) ...[
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment<String>(
                                value: 'TOTP',
                                icon: Icon(Icons.phonelink_lock_outlined, size: 18),
                                label: Text('Authenticator'),
                              ),
                              ButtonSegment<String>(
                                value: 'EMAIL',
                                icon: Icon(Icons.mail_outline_rounded, size: 18),
                                label: Text('Correo OTP'),
                              ),
                            ],
                            selected: {_metodoActivo},
                            onSelectionChanged: (seleccion) {
                              if (seleccion.isNotEmpty) {
                                _cambiarMetodo(seleccion.first);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (_metodoActivo == 'TOTP') ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colorScheme.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.phonelink_lock_outlined,
                                  color: colorScheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'Abre Google Authenticator y escribe el código de 6 dígitos de GestoPago Digital (se renueva cada 30 segundos).',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_metodoActivo == 'EMAIL' && !_correoYaSolicitado) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: colorScheme.outlineVariant),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Si no tienes acceso a Google Authenticator en este momento, envía un código temporal a tu correo registrado.',
                                  style: TextStyle(fontSize: 13),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: cargando
                                      ? null
                                      : () => _reenviarCodigo(metodoPreferido: 'EMAIL'),
                                  icon: const Icon(Icons.mail_outline_rounded),
                                  label: const Text('Enviar código al correo'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_metodoActivo == 'EMAIL' && _currentChallenge.correoEnviado == true) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.mark_email_read_outlined,
                                  color: Colors.green.shade700,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Enviamos tu código OTP de 6 dígitos a ${_currentChallenge.correoDestinoEnmascarado ?? _currentChallenge.correo}. Revisa tu bandeja de entrada o carpeta de spam.',
                                    style: TextStyle(
                                      color: Colors.green.shade900,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_metodoActivo == 'EMAIL' && _currentChallenge.codigoOtp.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colorScheme.secondary.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.key_outlined, size: 18, color: colorScheme.primary),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Código OTP generado para cuenta ${_currentChallenge.numeroCuenta}:',
                                      style: Theme.of(context).textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SelectableText(
                                      _currentChallenge.codigoOtp,
                                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 6,
                                            color: colorScheme.primary,
                                          ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton.icon(
                                      onPressed: () {
                                        setState(() {
                                          _otpController.text = _currentChallenge.codigoOtp;
                                          _errorMensaje = null;
                                        });
                                        Clipboard.setData(
                                          ClipboardData(text: _currentChallenge.codigoOtp),
                                        );
                                      },
                                      icon: const Icon(Icons.copy_rounded, size: 16),
                                      label: const Text('Usar código'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        if (_metodoActivo == 'EMAIL' && _correoYaSolicitado) ...[
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                size: 18,
                                color: _segundosRestantes > 60 ? colorScheme.primary : colorScheme.error,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _segundosRestantes > 0
                                    ? 'Expira en ${_formatearTiempo(_segundosRestantes)}'
                                    : 'El código ha expirado. Solicita uno nuevo.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: _segundosRestantes > 60 ? colorScheme.primary : colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 20),
                        Focus(
                          skipTraversal: true,
                          onFocusChange: (focused) => setState(() => _otpEnfocado = focused),
                          child: AuthTextField(
                            controller: _otpController,
                            label: 'Código de 6 dígitos',
                            hintText: 'Ej. 482910',
                            icon: Icons.pin_outlined,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() => _errorMensaje = null),
                            validator: (value) {
                              final text = (value ?? '').trim();
                              if (text.isEmpty) {
                                return 'Ingresa el código OTP de 6 dígitos.';
                              }
                              if (!RegExp(r'^[0-9]{6}$').hasMatch(text)) {
                                return 'El código debe contener exactamente 6 dígitos numéricos.';
                              }
                              return null;
                            },
                          ),
                        ),
                        FieldLiveStatusText(
                          valor: _otpController.text,
                          error: (_metodoActivo == 'EMAIL' && _correoYaSolicitado && _segundosRestantes <= 0)
                              ? 'El código expiró; solicita uno nuevo.'
                              : _otpController.text.trim().isEmpty
                                  ? 'Requerido'
                                  : !RegExp(r'^[0-9]{6}$').hasMatch(_otpController.text.trim())
                                      ? 'Faltan ${6 - _otpController.text.trim().length} dígitos numéricos.'
                                      : null,
                          activo: _otpEnfocado,
                          ayudaPendiente: _metodoActivo == 'TOTP'
                              ? '6 dígitos generados en Google Authenticator'
                              : '6 dígitos numéricos del código OTP',
                          ayudaValido: 'Código de 6 dígitos completo',
                        ),
                        const SizedBox(height: 12),
                        FormValidationSummaryBanner(
                          totalPendientes: ((_metodoActivo == 'EMAIL' &&
                                      (!_correoYaSolicitado || _segundosRestantes <= 0)) ||
                                  !RegExp(r'^[0-9]{6}$').hasMatch(_otpController.text.trim()))
                              ? 1
                              : 0,
                          textoListo: 'Código de 6 dígitos listo para verificar en el servidor.',
                        ),
                        if (_errorMensaje != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _errorMensaje!,
                                    style: TextStyle(color: colorScheme.onErrorContainer),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: (cargando ||
                                  (_metodoActivo == 'EMAIL' &&
                                      (!_correoYaSolicitado || _segundosRestantes <= 0)))
                              ? null
                              : _verificarCodigo,
                          icon: cargando
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.check_circle_outline),
                          label: Text(
                            cargando ? 'Verificando en el servidor...' : 'Confirmar y Acceder',
                          ),
                        ),
                        if (_metodoActivo == 'EMAIL' && _correoYaSolicitado) ...[
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: cargando ? null : () => _reenviarCodigo(metodoPreferido: 'EMAIL'),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Solicitar un nuevo código OTP'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

