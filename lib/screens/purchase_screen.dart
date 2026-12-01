import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_client.dart';
import '../models/cliente_models.dart';
import '../models/product_models.dart';
import '../models/transaction_models.dart';
import '../services/transaction_service.dart';
import '../state/session_controller.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/live_validation_widgets.dart';
import '../widgets/product_logo_avatar.dart';

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({
    required this.producto,
    required this.sessionController,
    this.transactionService,
    this.onVerHistorial,
    super.key,
  });

  final CatalogProduct producto;
  final SessionController sessionController;
  final TransactionService? transactionService;
  final VoidCallback? onVerHistorial;

  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _destinoController;
  late final TextEditingController _montoController;
  late final TextEditingController _cuentaController;
  final _codigo2faController = TextEditingController();

  late final TransactionService _service;

  bool _procesando = false;
  bool _solicitandoOtp = false;
  bool _operacionEnCurso = false;
  bool _simularProveedor = true;
  String? _otpGeneradoServidor;
  bool _correoEnviadoOtp = false;
  String? _correoDestinoOtp;
  String? _campoActivo;
  String? _errorFormulario;
  PurchaseTransactionResult? _resultadoOperacion;

  @override
  void initState() {
    super.initState();
    _service = widget.transactionService ??
        TransactionService(apiClient: widget.sessionController.apiClient);

    final sesion = widget.sessionController.sesionActual;
    _cuentaController = TextEditingController(
      text: sesion?.numeroCuenta ?? '4229215075268914',
    );
    _destinoController = TextEditingController();
    _montoController = TextEditingController(
      text: widget.producto.precio > 0 ? widget.producto.precio.toStringAsFixed(2) : '',
    );
  }

  @override
  void dispose() {
    _destinoController.dispose();
    _montoController.dispose();
    _cuentaController.dispose();
    _codigo2faController.dispose();
    super.dispose();
  }

  Future<void> _generarCodigo2FA() async {
    if (_solicitandoOtp || _procesando || _operacionEnCurso) return;

    final montoStr = _montoController.text.trim();
    final montoParsed = double.tryParse(montoStr);
    final precioFijo = widget.producto.precio > 0;
    final saldoActual = widget.sessionController.sesionActual?.saldoCuenta;

    if (!RegExp(r'^[0-9]+(?:\.[0-9]{1,2})?$').hasMatch(montoStr) ||
        montoParsed == null ||
        montoParsed <= 0 ||
        (precioFijo && (montoParsed - widget.producto.precio).abs() > 0.01)) {
      setState(
        () => _errorFormulario = 'Ingresa un importe válido antes de solicitar el código OTP.',
      );
      return;
    }

    if (saldoActual != null && montoParsed > saldoActual) {
      setState(
        () => _errorFormulario =
            'No cuentas con saldo suficiente (\$${saldoActual.toStringAsFixed(2)} MXN disponibles) para realizar esta compra.',
      );
      return;
    }

    final destino = _destinoController.text.trim();
    final destinoInvalido = widget.producto.esRecarga
        ? (!RegExp(r'^\d{10}$').hasMatch(destino) ||
            ClienteValidacion.digitosRepetidos10Regex.hasMatch(destino))
        : !ClienteValidacion.referenciaServicioRegex.hasMatch(destino);
    if (destinoInvalido) {
      setState(
        () => _errorFormulario = widget.producto.esRecarga
            ? 'Ingresa un número telefónico válido de 10 dígitos antes de solicitar el código OTP.'
            : 'Ingresa la referencia del servicio antes de solicitar el código OTP.',
      );
      return;
    }

    final cuenta = _cuentaController.text.trim();
    if (cuenta.isEmpty) {
      setState(() => _errorFormulario = 'Ingresa primero el número de cuenta bancaria.');
      return;
    }
    if (!ClienteValidacion.cuenta16Regex.hasMatch(cuenta)) {
      setState(
        () => _errorFormulario = 'La cuenta bancaria debe tener exactamente 16 dígitos numéricos.',
      );
      return;
    }

    _operacionEnCurso = true;
    setState(() {
      _solicitandoOtp = true;
      _errorFormulario = null;
    });
    try {
      final resultado = await _service.solicitarReto2FAParaCompra(cuenta);
      if (!mounted) return;
      setState(() {
        _correoEnviadoOtp = resultado.correoEnviado;
        _correoDestinoOtp = resultado.correoDestinoEnmascarado;
        if (resultado.codigoOtp.trim().isNotEmpty) {
          _otpGeneradoServidor = resultado.codigoOtp;
          _codigo2faController.text = resultado.codigoOtp;
        } else {
          _otpGeneradoServidor = null;
        }
        _solicitandoOtp = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorFormulario = e.message;
        _solicitandoOtp = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorFormulario = 'No fue posible generar el código OTP en el servidor.';
        _solicitandoOtp = false;
      });
    } finally {
      _operacionEnCurso = false;
    }
  }

  Future<void> _solicitarConfirmacionYComprar() async {
    if (_procesando || _solicitandoOtp || _operacionEnCurso) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _errorFormulario = null);

    final monto = double.tryParse(_montoController.text.trim()) ?? 0.0;
    final destino = _destinoController.text.trim();
    final cuenta = _cuentaController.text.trim();

    final confirmar = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.verified_outlined,
          size: 44,
          color: Theme.of(ctx).colorScheme.primary,
        ),
        title: const Text(
          'Confirmar Intención de Compra',
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Por favor verifica los datos antes de autorizar el cargo a tu cuenta:',
            ),
            const SizedBox(height: 14),
            _FilaResumenModal(etiqueta: 'Producto:', valor: widget.producto.nombre),
            _FilaResumenModal(etiqueta: 'Servicio:', valor: widget.producto.servicio),
            _FilaResumenModal(
              etiqueta: widget.producto.esRecarga ? 'Teléfono destino:' : 'Referencia:',
              valor: destino,
            ),
            _FilaResumenModal(etiqueta: 'Cuenta de cargo:', valor: cuenta),
            _FilaResumenModal(
              etiqueta: 'Importe total:',
              valor: '\$${monto.toStringAsFixed(2)} MXN',
              destacar: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.lock_open_rounded),
            label: const Text('Confirmar y Pagar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted || _operacionEnCurso) return;

    _operacionEnCurso = true;
    setState(() => _procesando = true);
    try {
      final resultado = await _service.procesarCompra(
        producto: widget.producto,
        numeroCuenta: cuenta,
        monto: monto,
        destino: destino,
        codigo2FA: _codigo2faController.text.trim(),
        simular: _simularProveedor,
      );

      if (!mounted) return;
      if (resultado.exitoso && resultado.nuevoSaldoCuenta != null) {
        widget.sessionController.actualizarSaldoLocal(resultado.nuevoSaldoCuenta);
      }
      setState(() {
        _procesando = false;
        _resultadoOperacion = resultado;
      });
    } finally {
      _operacionEnCurso = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _resultadoOperacion == null
              ? 'Realizar Compra GestoPago'
              : 'Resultado de la Operación',
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: _resultadoOperacion != null
                  ? PurchaseResultReceiptCard(
                      resultado: _resultadoOperacion!,
                      onNuevaOperacion: () => Navigator.pop(context, _resultadoOperacion),
                      onIrAHistorial: widget.onVerHistorial == null
                          ? null
                          : () {
                              Navigator.pop(context, _resultadoOperacion);
                              widget.onVerHistorial!();
                            },
                    )
                  : _construirFormularioCompra(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _construirFormularioCompra(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final saldoActual = widget.sessionController.sesionActual?.saldoCuenta;
    final precioFijo = widget.producto.precio > 0;

    final destinoTexto = _destinoController.text.trim();
    final errorDestinoVivo = widget.producto.esRecarga
        ? (destinoTexto.isEmpty
            ? 'Requerido'
            : !RegExp(r'^\d{10}$').hasMatch(destinoTexto)
                ? 'Faltan ${10 - destinoTexto.length} dígitos para completar 10 dígitos.'
                : ClienteValidacion.digitosRepetidos10Regex.hasMatch(destinoTexto)
                    ? 'No se permite repetir el mismo dígito 10 veces.'
                    : null)
        : (destinoTexto.isEmpty
            ? 'Requerido'
            : !ClienteValidacion.referenciaServicioRegex.hasMatch(destinoTexto)
                ? 'Usa de 4 a 40 caracteres alfanuméricos o guión sin espacios.'
                : null);

    final montoStr = _montoController.text.trim();
    final montoParsed = double.tryParse(montoStr);
    final saldoInsuficiente =
        saldoActual != null && montoParsed != null && montoParsed > saldoActual;
    final errorMontoVivo = montoStr.isEmpty
        ? 'Requerido'
        : (!RegExp(r'^[0-9]+(?:\.[0-9]{1,2})?$').hasMatch(montoStr) ||
                montoParsed == null ||
                montoParsed <= 0)
            ? 'Debe ser mayor a \$0.00 con hasta 2 decimales.'
            : (precioFijo && (montoParsed - widget.producto.precio).abs() > 0.01)
                ? 'Importe fijo requerido: \$${widget.producto.precio.toStringAsFixed(2)} MXN.'
                : saldoInsuficiente
                    ? 'Supera tu saldo disponible (\$${saldoActual.toStringAsFixed(2)} MXN).'
                    : null;

    final cuentaTexto = _cuentaController.text.trim();
    final errorCuentaVivo = cuentaTexto.isEmpty
        ? 'Requerido'
        : !ClienteValidacion.cuenta16Regex.hasMatch(cuentaTexto)
            ? 'Faltan ${16 - cuentaTexto.length} dígitos para completar 16 dígitos.'
            : null;

    final otpTexto = _codigo2faController.text.trim();
    final errorOtpVivo = otpTexto.isEmpty
        ? 'Requerido'
        : !RegExp(r'^[0-9]{6}$').hasMatch(otpTexto)
            ? 'Faltan ${6 - otpTexto.length} dígitos del código OTP.'
            : null;

    final pendientesCompra = (errorDestinoVivo != null ? 1 : 0) +
        (errorMontoVivo != null ? 1 : 0) +
        (errorCuentaVivo != null ? 1 : 0) +
        (errorOtpVivo != null ? 1 : 0);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProductLogoAvatar(producto: widget.producto, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.producto.nombre,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${widget.producto.servicio} • ID #${widget.producto.idProducto}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (saldoActual != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          widget.sessionController.saldoOculto
                              ? 'Saldo disponible: \$ •••••• MXN'
                              : 'Saldo disponible: \$${saldoActual.toStringAsFixed(2)} MXN',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  widget.producto.esRecarga
                      ? 'Ingresa el número celular de 10 dígitos al que se aplicará la recarga.'
                      : 'Ingresa el número de contrato, cuenta o referencia impreso en tu recibo.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Focus(
                skipTraversal: true,
                onFocusChange: (focused) {
                  setState(() {
                    if (focused) {
                      _campoActivo = 'destino';
                    } else if (_campoActivo == 'destino') {
                      _campoActivo = null;
                    }
                  });
                },
                child: AuthTextField(
                  controller: _destinoController,
                  label: widget.producto.esRecarga
                      ? 'Número telefónico (10 dígitos)'
                      : 'Referencia de pago del servicio',
                  hintText: widget.producto.esRecarga
                      ? 'Ej. 5512345678'
                      : 'Ej. número de contrato o recibo',
                  icon: widget.producto.esRecarga
                      ? Icons.phone_iphone_rounded
                      : Icons.qr_code_rounded,
                  keyboardType: widget.producto.esRecarga
                      ? TextInputType.phone
                      : TextInputType.text,
                  maxLength: widget.producto.esRecarga ? 10 : 40,
                  inputFormatters: widget.producto.esRecarga
                      ? [FilteringTextInputFormatter.digitsOnly]
                      : [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-]'))],
                  onChanged: (_) => setState(() => _errorFormulario = null),
                  validator: (val) {
                    final text = (val ?? '').trim();
                    if (text.isEmpty) {
                      return widget.producto.esRecarga
                          ? 'Ingresa el número telefónico de 10 dígitos.'
                          : 'Ingresa la referencia del servicio.';
                    }
                    if (widget.producto.esRecarga) {
                      if (ClienteValidacion.validarTelefono10(text) != null) {
                        return 'El teléfono debe tener exactamente 10 dígitos numéricos.';
                      }
                      return null;
                    }
                    return ClienteValidacion.validarReferenciaServicio(text);
                  },
                ),
              ),
              FieldLiveStatusText(
                valor: _destinoController.text,
                error: errorDestinoVivo,
                activo: _campoActivo == 'destino',
                ayudaPendiente: widget.producto.esRecarga
                    ? '10 dígitos numéricos del celular sin espacios'
                    : '4 a 40 caracteres alfanuméricos de referencia',
                ayudaValido: widget.producto.esRecarga
                    ? 'Número de 10 dígitos válido'
                    : 'Referencia válida',
              ),
              const SizedBox(height: 16),
              Focus(
                skipTraversal: true,
                onFocusChange: (focused) {
                  setState(() {
                    if (focused) {
                      _campoActivo = 'monto';
                    } else if (_campoActivo == 'monto') {
                      _campoActivo = null;
                    }
                  });
                },
                child: AuthTextField(
                  controller: _montoController,
                  label: 'Importe de la operación (MXN)',
                  hintText: precioFijo ? null : 'Ej. 150.00',
                  readOnly: precioFijo,
                  icon: Icons.attach_money_rounded,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (_) => setState(() => _errorFormulario = null),
                  validator: (val) {
                    final raw = (val ?? '').trim();
                    final parsed = double.tryParse(raw);
                    if (!RegExp(r'^[0-9]+(?:\.[0-9]{1,2})?$').hasMatch(raw) ||
                        parsed == null ||
                        parsed <= 0) {
                      return 'Ingresa un monto válido mayor a \$0.00.';
                    }
                    if (precioFijo && (parsed - widget.producto.precio).abs() > 0.01) {
                      return 'El monto para este paquete es fijo de \$${widget.producto.precio.toStringAsFixed(2)}.';
                    }
                    if (saldoActual != null && parsed > saldoActual) {
                      return 'Saldo insuficiente en la cuenta (\$${saldoActual.toStringAsFixed(2)} disponibles).';
                    }
                    return null;
                  },
                ),
              ),
              FieldLiveStatusText(
                valor: _montoController.text,
                error: errorMontoVivo,
                activo: _campoActivo == 'monto',
                ayudaPendiente: 'importe positivo en MXN con hasta 2 decimales',
                ayudaValido: precioFijo ? 'Importe fijo del paquete' : 'Importe verificado',
              ),
              const SizedBox(height: 16),
              Focus(
                skipTraversal: true,
                onFocusChange: (focused) {
                  setState(() {
                    if (focused) {
                      _campoActivo = 'cuenta';
                    } else if (_campoActivo == 'cuenta') {
                      _campoActivo = null;
                    }
                  });
                },
                child: AuthTextField(
                  controller: _cuentaController,
                  label: 'Cuenta bancaria de cargo',
                  icon: Icons.credit_card_rounded,
                  keyboardType: TextInputType.number,
                  readOnly: true,
                  maxLength: 16,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  validator: (val) => ClienteValidacion.validarCuenta16(val ?? ''),
                ),
              ),
              FieldLiveStatusText(
                valor: _cuentaController.text,
                error: errorCuentaVivo,
                activo: _campoActivo == 'cuenta',
                ayudaPendiente: '16 dígitos numéricos de la cuenta de cargo',
                ayudaValido: 'Cuenta vinculada a tu sesión (solo lectura)',
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, otpConstraints) {
                  final campoOtp = Focus(
                    skipTraversal: true,
                    onFocusChange: (focused) {
                      setState(() {
                        if (focused) {
                          _campoActivo = 'otp';
                        } else if (_campoActivo == 'otp') {
                          _campoActivo = null;
                        }
                      });
                    },
                    child: AuthTextField(
                      controller: _codigo2faController,
                      label: 'Código 2FA OTP (6 dígitos) *',
                      hintText: 'Ingresa el código de 6 dígitos',
                      icon: Icons.security_rounded,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onChanged: (_) => setState(() => _errorFormulario = null),
                      validator: (val) {
                        final text = (val ?? '').trim();
                        if (text.isEmpty) {
                          return 'Solicita e ingresa el código 2FA de 6 dígitos.';
                        }
                        if (!RegExp(r'^[0-9]{6}$').hasMatch(text)) {
                          return 'El código 2FA debe tener exactamente 6 dígitos numéricos.';
                        }
                        return null;
                      },
                    ),
                  );
                  final botonOtp = FilledButton.tonalIcon(
                    onPressed: _solicitandoOtp ? null : _generarCodigo2FA,
                    icon: _solicitandoOtp
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.key_rounded),
                    label: const Text('Generar OTP'),
                  );

                  if (otpConstraints.maxWidth < 460) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        campoOtp,
                        const SizedBox(height: 10),
                        SizedBox(height: 48, child: botonOtp),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: campoOtp),
                      const SizedBox(width: 10),
                      SizedBox(height: 54, child: botonOtp),
                    ],
                  );
                },
              ),
              FieldLiveStatusText(
                valor: _codigo2faController.text,
                error: errorOtpVivo,
                activo: _campoActivo == 'otp',
                ayudaPendiente: 'solicita o escribe los 6 dígitos del código OTP',
                ayudaValido: 'Código OTP de 6 dígitos listo',
              ),
              if (saldoInsuficiente) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.error_outline_rounded, size: 15, color: Colors.red.shade700),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Saldo insuficiente para esta compra; no es posible solicitar el código OTP.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (_otpGeneradoServidor != null && _otpGeneradoServidor!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.check_circle_rounded, size: 16, color: colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Código OTP generado en el servidor y autocompletado: $_otpGeneradoServidor',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (_correoEnviadoOtp) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.mark_email_read_outlined, size: 16, color: Colors.green.shade700),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Código de autorización enviado al correo ${_correoDestinoOtp ?? widget.sessionController.sesionActual?.correo ?? 'registrado'}.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Modo evaluación bancaria (Evitar bloqueo de IP de GestoPago)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Ejecuta validación real en BD, 2FA, descuento atómico de saldo y registro de transacción.',
                  style: TextStyle(fontSize: 12),
                ),
                value: _simularProveedor,
                onChanged: (val) => setState(() => _simularProveedor = val),
              ),
              if (_errorFormulario != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _errorFormulario!,
                    style: TextStyle(color: colorScheme.onErrorContainer),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FormValidationSummaryBanner(
                totalPendientes: pendientesCompra,
                textoListo: 'Datos de pago y autorización 2FA completos para confirmar.',
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _procesando ? null : _solicitarConfirmacionYComprar,
                icon: _procesando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.payments_outlined),
                label: Text(
                  _procesando ? 'Procesando en GestoPago...' : 'Continuar a Confirmación',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PurchaseResultReceiptCard extends StatelessWidget {
  const PurchaseResultReceiptCard({
    required this.resultado,
    required this.onNuevaOperacion,
    this.onIrAHistorial,
    super.key,
  });

  final PurchaseTransactionResult resultado;
  final VoidCallback onNuevaOperacion;
  final VoidCallback? onIrAHistorial;

  @override
  Widget build(BuildContext context) {
    final config = _EstiloEstadoResultado.desde(resultado.estadoVisual, Theme.of(context).colorScheme);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: config.colorBorde, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: config.colorFondoIcono,
              child: Icon(config.icono, size: 40, color: config.colorIcono),
            ),
            const SizedBox(height: 16),
            Text(
              config.tituloEstado,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: config.colorIcono,
                  ),
            ),
            if (resultado.exitoso ||
                resultado.motivoRechazo == null ||
                resultado.motivoRechazo != resultado.mensaje) ...[
              const SizedBox(height: 6),
              Text(
                resultado.mensaje,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (resultado.exitoso && resultado.ticketEnviadoPorCorreo) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Text(
                  'Ticket enviado a tu correo electrónico.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.green.shade800,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _FilaDetalleComprobante(
                    etiqueta: 'Estado de la operación',
                    valor: config.etiquetaCorta,
                  ),
                  if (!resultado.exitoso && resultado.motivoRechazo != null)
                    _FilaDetalleComprobante(
                      etiqueta: 'Motivo específico del rechazo',
                      valor: resultado.motivoRechazo!,
                    ),
                  if (!resultado.exitoso &&
                      resultado.codigo != null &&
                      resultado.codigo!.isNotEmpty)
                    _FilaDetalleComprobante(
                      etiqueta: 'Código de rechazo',
                      valor: resultado.codigo!,
                    ),
                  _FilaDetalleComprobante(
                    etiqueta: 'Producto adquirido',
                    valor: resultado.nombreProducto ?? 'Producto #${resultado.idProducto ?? "-"}',
                  ),
                  _FilaDetalleComprobante(
                    etiqueta: 'Importe de la operación',
                    valor: '\$${resultado.monto.toStringAsFixed(2)} MXN',
                  ),
                  _FilaDetalleComprobante(
                    etiqueta: 'Destino / Referencia',
                    valor: resultado.destinoMostrar,
                  ),
                  _FilaDetalleComprobante(
                    etiqueta: 'Folio UPC',
                    valor: resultado.upc,
                  ),
                  if (resultado.idTx != null)
                    _FilaDetalleComprobante(
                      etiqueta: 'Referencia GestoPago (idTx)',
                      valor: resultado.idTx!,
                    ),
                  if (resultado.numAutorizacion != null)
                    _FilaDetalleComprobante(
                      etiqueta: 'Número de Autorización',
                      valor: resultado.numAutorizacion!,
                    ),
                  _FilaDetalleComprobante(
                    etiqueta: 'Fecha y hora',
                    valor: resultado.fechaMostrar,
                  ),
                  if (resultado.numeroCuenta != null)
                    _FilaDetalleComprobante(
                      etiqueta: 'Cuenta bancaria',
                      valor: resultado.numeroCuenta!,
                    ),
                  if (resultado.nuevoSaldoCuenta != null)
                    _FilaDetalleComprobante(
                      etiqueta: 'Nuevo saldo disponible',
                      valor: '\$${resultado.nuevoSaldoCuenta!.toStringAsFixed(2)} MXN',
                    ),
                  if (resultado.pin != null && resultado.pin!.isNotEmpty) ...[
                    const Divider(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'PIN / Código: ${resultado.pin}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: resultado.pin!));
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                        ),
                      ],
                    ),
                  ],
                  if (resultado.legend != null && resultado.legend!.trim().isNotEmpty) ...[
                    const Divider(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Leyenda',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            resultado.legend!.trim(),
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (resultado.exitoso && onIrAHistorial != null) ...[
              FilledButton.icon(
                onPressed: onIrAHistorial,
                icon: const Icon(Icons.receipt_long_rounded),
                label: const Text('Ver en Mi Historial de Compras Exitosas'),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: onNuevaOperacion,
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Volver al Catálogo'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaResumenModal extends StatelessWidget {
  const _FilaResumenModal({
    required this.etiqueta,
    required this.valor,
    this.destacar = false,
  });

  final String etiqueta;
  final String valor;
  final bool destacar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(etiqueta, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: destacar ? 15 : 13,
                fontWeight: destacar ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaDetalleComprobante extends StatelessWidget {
  const _FilaDetalleComprobante({
    required this.etiqueta,
    required this.valor,
  });

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstiloEstadoResultado {
  const _EstiloEstadoResultado({
    required this.tituloEstado,
    required this.etiquetaCorta,
    required this.icono,
    required this.colorIcono,
    required this.colorFondoIcono,
    required this.colorBorde,
  });

  final String tituloEstado;
  final String etiquetaCorta;
  final IconData icono;
  final Color colorIcono;
  final Color colorFondoIcono;
  final Color colorBorde;

  static _EstiloEstadoResultado desde(EstadoCompraResultado estado, ColorScheme scheme) {
    switch (estado) {
      case EstadoCompraResultado.exitosa:
        return _EstiloEstadoResultado(
          tituloEstado: '¡Compra Exitosa!',
          etiquetaCorta: 'EXITOSA (Confirmada)',
          icono: Icons.check_circle_rounded,
          colorIcono: Colors.green.shade800,
          colorFondoIcono: Colors.green.withValues(alpha: 0.16),
          colorBorde: Colors.green.shade400,
        );
      case EstadoCompraResultado.rechazada:
        return _EstiloEstadoResultado(
          tituloEstado: 'Compra Rechazada',
          etiquetaCorta: 'RECHAZADA (Sin cargo)',
          icono: Icons.cancel_rounded,
          colorIcono: scheme.error,
          colorFondoIcono: scheme.errorContainer,
          colorBorde: scheme.error,
        );
      case EstadoCompraResultado.pendiente:
        return _EstiloEstadoResultado(
          tituloEstado: 'Compra Pendiente de Conciliación',
          etiquetaCorta: 'PENDIENTE (En verificación)',
          icono: Icons.hourglass_top_rounded,
          colorIcono: Colors.amber.shade900,
          colorFondoIcono: Colors.amber.withValues(alpha: 0.2),
          colorBorde: Colors.amber.shade700,
        );
      case EstadoCompraResultado.errorComunicacion:
        return _EstiloEstadoResultado(
          tituloEstado: 'Error de Comunicación',
          etiquetaCorta: 'ERROR DE COMUNICACIÓN',
          icono: Icons.wifi_off_rounded,
          colorIcono: Colors.deepOrange.shade800,
          colorFondoIcono: Colors.deepOrange.withValues(alpha: 0.16),
          colorBorde: Colors.deepOrange.shade400,
        );
    }
  }
}
