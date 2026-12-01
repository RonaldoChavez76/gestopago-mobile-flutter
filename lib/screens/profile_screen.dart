import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_client.dart';
import '../models/auth_models.dart';
import '../models/cliente_models.dart';
import '../services/cliente_service.dart';
import '../state/session_controller.dart';
import '../utils/input_formatters.dart';
import '../widgets/bbva_client_card.dart';
import '../widgets/live_validation_widgets.dart';
import '../widgets/responsive_form_grid.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.sessionController,
    this.clienteService,
    super.key,
  });

  final SessionController sessionController;
  final ClienteService? clienteService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ClienteService _clienteService;

  bool _cargandoPerfil = true;
  String? _errorCarga;
  ClientePerfil? _perfil;

  bool _guardandoPerfil = false;
  bool _guardandoPerfilLock = false;
  bool _intentoGuardarPerfil = false;
  String? _errorPerfil;
  String? _exitoPerfil;

  bool _guardandoPassword = false;
  bool _guardandoPasswordLock = false;
  String? _campoActivo;
  String? _errorPassword;
  String? _exitoPassword;

  bool _totpHabilitado = false;
  bool _cargandoTotp = false;
  TotpConfiguracion? _configTotp;
  String? _errorTotp;
  String? _exitoTotp;

  final _primerNombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _apellidoPaternoCtrl = TextEditingController();
  final _apellidoMaternoCtrl = TextEditingController();
  final _fechaNacCtrl = TextEditingController();
  String _sexoSeleccionado = 'MASCULINO';
  final _nacionalidadCtrl = TextEditingController();
  final _estadoCivilCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _telefonoMovilCtrl = TextEditingController();
  final _telefonoAltCtrl = TextEditingController();
  final _ocupacionCtrl = TextEditingController();
  final _empresaCtrl = TextEditingController();
  final _ingresoCtrl = TextEditingController();

  final _calleCtrl = TextEditingController();
  final _numExtCtrl = TextEditingController();
  final _numIntCtrl = TextEditingController();
  final _coloniaCtrl = TextEditingController();
  final _municipioCtrl = TextEditingController();
  final _estadoCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();
  final _paisCtrl = TextEditingController();

  final _passwordActualCtrl = TextEditingController();
  final _passwordNuevaCtrl = TextEditingController();
  final _confirmarPasswordCtrl = TextEditingController();
  final _totpCodigoCtrl = TextEditingController();
  final _totpPasswordDesactivarCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _clienteService =
        widget.clienteService ?? ClienteService(apiClient: widget.sessionController.apiClient);
    widget.sessionController.addListener(_onControllerChanged);
    _cargarPerfil();
    _cargarEstadoTotp();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.sessionController.removeListener(_onControllerChanged);
    _primerNombreCtrl.dispose();
    _segundoNombreCtrl.dispose();
    _apellidoPaternoCtrl.dispose();
    _apellidoMaternoCtrl.dispose();
    _fechaNacCtrl.dispose();
    _nacionalidadCtrl.dispose();
    _estadoCivilCtrl.dispose();
    _correoCtrl.dispose();
    _telefonoMovilCtrl.dispose();
    _telefonoAltCtrl.dispose();
    _ocupacionCtrl.dispose();
    _empresaCtrl.dispose();
    _ingresoCtrl.dispose();
    _calleCtrl.dispose();
    _numExtCtrl.dispose();
    _numIntCtrl.dispose();
    _coloniaCtrl.dispose();
    _municipioCtrl.dispose();
    _estadoCtrl.dispose();
    _cpCtrl.dispose();
    _paisCtrl.dispose();
    _passwordActualCtrl.dispose();
    _passwordNuevaCtrl.dispose();
    _confirmarPasswordCtrl.dispose();
    _totpCodigoCtrl.dispose();
    _totpPasswordDesactivarCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarEstadoTotp() async {
    try {
      final estado = await widget.sessionController.authService.consultarEstadoTotp();
      if (!mounted) return;
      setState(() => _totpHabilitado = estado.habilitado);
    } catch (_) {}
  }

  Future<void> _configurarTotp() async {
    if (_cargandoTotp) return;
    setState(() {
      _cargandoTotp = true;
      _errorTotp = null;
      _exitoTotp = null;
    });
    try {
      final config = await widget.sessionController.authService.configurarTotp();
      if (!mounted) return;
      _totpCodigoCtrl.clear();
      setState(() => _configTotp = config);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorTotp = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorTotp = 'No se pudo generar el código QR de Google Authenticator.');
    } finally {
      if (mounted) {
        setState(() => _cargandoTotp = false);
      }
    }
  }

  Future<void> _activarTotp() async {
    if (_cargandoTotp) return;
    final codigo = _totpCodigoCtrl.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(codigo)) {
      setState(() => _errorTotp = 'Ingresa el código de 6 dígitos mostrado en Google Authenticator.');
      return;
    }
    setState(() {
      _cargandoTotp = true;
      _errorTotp = null;
      _exitoTotp = null;
    });
    try {
      final estado = await widget.sessionController.authService.activarTotp(codigo);
      if (!mounted) return;
      _totpCodigoCtrl.clear();
      setState(() {
        _totpHabilitado = estado.habilitado;
        _configTotp = null;
        _exitoTotp =
            'Google Authenticator activado correctamente. Ya puedes elegirlo al iniciar sesión.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorTotp = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorTotp = 'El código ingresado no coincide con Google Authenticator.');
    } finally {
      if (mounted) {
        setState(() => _cargandoTotp = false);
      }
    }
  }

  Future<void> _desactivarTotp() async {
    if (_cargandoTotp) return;
    final password = _totpPasswordDesactivarCtrl.text;
    if (password.trim().isEmpty) {
      setState(() => _errorTotp = 'Ingresa tu contraseña actual para desactivar Google Authenticator.');
      return;
    }
    setState(() {
      _cargandoTotp = true;
      _errorTotp = null;
      _exitoTotp = null;
    });
    try {
      final estado = await widget.sessionController.authService.desactivarTotp(password);
      if (!mounted) return;
      _totpPasswordDesactivarCtrl.clear();
      setState(() {
        _totpHabilitado = estado.habilitado;
        _configTotp = null;
        _exitoTotp =
            'Google Authenticator desactivado. Seguirá disponible el código OTP por correo.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorTotp = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorTotp = 'No se pudo desactivar Google Authenticator.');
    } finally {
      if (mounted) {
        setState(() => _cargandoTotp = false);
      }
    }
  }

  void _aplicarPerfilAControllers(ClientePerfil perfil) {
    _primerNombreCtrl.text = perfil.primerNombre;
    _segundoNombreCtrl.text = perfil.segundoNombre;
    _apellidoPaternoCtrl.text = perfil.apellidoPaterno;
    _apellidoMaternoCtrl.text = perfil.apellidoMaterno;
    _fechaNacCtrl.text = perfil.fechaNacimiento;
    _sexoSeleccionado = perfil.sexo.trim().toUpperCase() == 'FEMENINO' ? 'FEMENINO' : 'MASCULINO';
    _nacionalidadCtrl.text = perfil.nacionalidad;
    _estadoCivilCtrl.text = perfil.estadoCivil;
    _correoCtrl.text = perfil.correo;
    _telefonoMovilCtrl.text = perfil.telefonoMovil;
    _telefonoAltCtrl.text = perfil.telefonoAlternativo;
    _ocupacionCtrl.text = perfil.ocupacion;
    _empresaCtrl.text = perfil.empresa;
    _ingresoCtrl.text = perfil.ingresoMensual;
    _calleCtrl.text = perfil.domicilio.calle;
    _numExtCtrl.text = perfil.domicilio.numeroExterior;
    _numIntCtrl.text = perfil.domicilio.numeroInterior;
    _coloniaCtrl.text = perfil.domicilio.colonia;
    _municipioCtrl.text = perfil.domicilio.municipio;
    _estadoCtrl.text = perfil.domicilio.estado;
    _cpCtrl.text = perfil.domicilio.codigoPostal;
    _paisCtrl.text = perfil.domicilio.pais;
  }

  ClientePerfil _construirPerfilDesdeControllers(ClientePerfil base) {
    return ClientePerfil(
      id: base.id,
      primerNombre: _primerNombreCtrl.text,
      segundoNombre: _segundoNombreCtrl.text,
      apellidoPaterno: _apellidoPaternoCtrl.text,
      apellidoMaterno: _apellidoMaternoCtrl.text,
      fechaNacimiento: _fechaNacCtrl.text,
      curp: base.curp,
      rfc: base.rfc,
      sexo: _sexoSeleccionado,
      nacionalidad: _nacionalidadCtrl.text,
      estadoCivil: _estadoCivilCtrl.text,
      correo: _correoCtrl.text,
      telefonoMovil: _telefonoMovilCtrl.text,
      telefonoAlternativo: _telefonoAltCtrl.text,
      ocupacion: _ocupacionCtrl.text,
      empresa: _empresaCtrl.text,
      ingresoMensual: _ingresoCtrl.text,
      activo: base.activo,
      domicilio: DomicilioPerfil(
        calle: _calleCtrl.text,
        numeroExterior: _numExtCtrl.text,
        numeroInterior: _numIntCtrl.text,
        colonia: _coloniaCtrl.text,
        municipio: _municipioCtrl.text,
        estado: _estadoCtrl.text,
        codigoPostal: _cpCtrl.text,
        pais: _paisCtrl.text,
      ),
    );
  }

  Future<void> _cargarPerfil() async {
    setState(() {
      _cargandoPerfil = true;
      _errorCarga = null;
    });

    try {
      var clienteId = widget.sessionController.sesionActual?.clienteId;
      if (clienteId == null) {
        await widget.sessionController.verificarVigenciaSesion();
        clienteId = widget.sessionController.sesionActual?.clienteId;
      }
      if (clienteId == null) {
        if (!mounted) return;
        setState(() {
          _errorCarga =
              'No se identificó tu identificador de cliente. Cierra sesión e inicia nuevamente.';
        });
        return;
      }
      final datosRaw = await _clienteService.consultarPerfil(clienteId);
      if (!mounted) return;
      final sexoNorm = datosRaw.sexo.trim().toUpperCase() == 'FEMENINO' ? 'FEMENINO' : 'MASCULINO';
      final datos = ClientePerfil(
        id: datosRaw.id,
        primerNombre: datosRaw.primerNombre,
        segundoNombre: datosRaw.segundoNombre,
        apellidoPaterno: datosRaw.apellidoPaterno,
        apellidoMaterno: datosRaw.apellidoMaterno,
        fechaNacimiento: datosRaw.fechaNacimiento,
        curp: datosRaw.curp,
        rfc: datosRaw.rfc,
        sexo: sexoNorm,
        nacionalidad: datosRaw.nacionalidad,
        estadoCivil: datosRaw.estadoCivil,
        correo: datosRaw.correo,
        telefonoMovil: datosRaw.telefonoMovil,
        telefonoAlternativo: datosRaw.telefonoAlternativo,
        ocupacion: datosRaw.ocupacion,
        empresa: datosRaw.empresa,
        ingresoMensual: datosRaw.ingresoMensual,
        activo: datosRaw.activo,
        domicilio: datosRaw.domicilio,
      );
      _aplicarPerfilAControllers(datos);
      setState(() {
        _perfil = datos;
      });
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;
      if (!mounted) return;
      setState(() {
        _errorCarga = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorCarga = 'No fue posible consultar tu perfil de cliente.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _cargandoPerfil = false;
        });
      }
    }
  }

  Future<void> _guardarPerfil() async {
    final base = _perfil;
    if (base == null || _guardandoPerfil || _guardandoPerfilLock) return;

    final candidato = _construirPerfilDesdeControllers(base);
    final errores = ClienteValidacion.validarCamposBase(candidato);
    if (errores.isNotEmpty) {
      setState(() {
        _intentoGuardarPerfil = true;
        _errorPerfil =
            'Corrige los ${errores.length} campos con observaciones antes de actualizar tu perfil.';
        _exitoPerfil = null;
      });
      return;
    }

    if (!ClienteValidacion.tieneCambiosPerfil(candidato, base)) {
      setState(() {
        _errorPerfil = 'No realizaste ningún cambio en tus datos actuales.';
        _exitoPerfil = null;
      });
      return;
    }

    _guardandoPerfilLock = true;
    setState(() {
      _guardandoPerfil = true;
      _errorPerfil = null;
      _exitoPerfil = null;
    });

    try {
      final actualizado = await _clienteService.actualizarPerfil(base.id, candidato);
      if (!mounted) return;
      _aplicarPerfilAControllers(actualizado);
      widget.sessionController.actualizarPerfilLocal(
        nombreCliente: actualizado.nombreCompleto,
        correo: actualizado.correo,
      );
      setState(() {
        _perfil = actualizado;
        _intentoGuardarPerfil = false;
        _exitoPerfil = 'Los datos de tu cuenta y domicilio fueron actualizados correctamente.';
      });
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;
      if (!mounted) return;
      setState(() {
        _errorPerfil = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorPerfil = 'No fue posible actualizar los datos del cliente.';
      });
    } finally {
      _guardandoPerfilLock = false;
      if (mounted) {
        setState(() {
          _guardandoPerfil = false;
        });
      }
    }
  }

  Future<void> _cambiarPassword() async {
    if (_guardandoPassword || _guardandoPasswordLock) return;

    setState(() {
      _errorPassword = null;
      _exitoPassword = null;
    });

    final actual = _passwordActualCtrl.text;
    final nueva = _passwordNuevaCtrl.text;
    final confirmar = _confirmarPasswordCtrl.text;

    if (actual.trim().isEmpty || RegExp(r'\s').hasMatch(actual)) {
      setState(() => _errorPassword = 'Ingresa tu contraseña actual sin espacios en blanco.');
      return;
    }
    final errNueva = ClienteValidacion.validarPassword(nueva);
    if (errNueva != null) {
      setState(() => _errorPassword = errNueva);
      return;
    }
    if (nueva == actual) {
      setState(
        () => _errorPassword =
            'La nueva contraseña debe ser diferente a tu contraseña actual.',
      );
      return;
    }
    if (nueva != confirmar) {
      setState(() => _errorPassword = 'Las contraseñas nuevas no coinciden.');
      return;
    }

    _guardandoPasswordLock = true;
    setState(() => _guardandoPassword = true);

    try {
      var usuarioId = widget.sessionController.sesionActual?.usuarioId;
      if (usuarioId == null) {
        await widget.sessionController.verificarVigenciaSesion();
        usuarioId = widget.sessionController.sesionActual?.usuarioId;
      }
      if (usuarioId == null) {
        if (!mounted) return;
        setState(() {
          _errorPassword =
              'No se identificó tu usuario. Cierra sesión e inicia nuevamente para sincronizar.';
        });
        return;
      }

      final mensaje = await _clienteService.cambiarPassword(
        usuarioId: usuarioId,
        passwordActual: actual.trim(),
        passwordNueva: nueva,
      );
      if (!mounted) return;
      _passwordActualCtrl.clear();
      _passwordNuevaCtrl.clear();
      _confirmarPasswordCtrl.clear();
      setState(() {
        _exitoPassword = mensaje;
      });
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;
      if (!mounted) return;
      setState(() => _errorPassword = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorPassword = 'No fue posible actualizar la contraseña.');
    } finally {
      _guardandoPasswordLock = false;
      if (mounted) {
        setState(() => _guardandoPassword = false);
      }
    }
  }

  Future<void> _abrirModalBaja() async {
    final base = _perfil;
    final clienteId = base?.id ?? widget.sessionController.sesionActual?.clienteId;
    if (clienteId == null) return;

    var confirmTexto = '';
    var procesandoDialogo = false;
    String? errorDialogo;

    final confirmado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final habilitado =
                confirmTexto.trim().toUpperCase() == 'BAJA' && !procesandoDialogo;

            return AlertDialog(
              title: const Text('Confirmar Baja Lógica de Cuenta'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Al confirmar, tu perfil, usuario y cuentas bancarias quedarán inactivos y se cerrarán todas tus sesiones activas.',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    inputFormatters: [ValidacionFormatters.antiScript],
                    decoration: const InputDecoration(
                      labelText: 'Escribe BAJA para confirmar',
                      hintText: 'BAJA',
                    ),
                    onChanged: (valor) => setDialogState(() => confirmTexto = valor),
                  ),
                  if (errorDialogo != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorDialogo!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      procesandoDialogo ? null : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
                  onPressed: habilitado
                      ? () async {
                          setDialogState(() {
                            procesandoDialogo = true;
                            errorDialogo = null;
                          });
                          try {
                            await _clienteService.darDeBaja(clienteId);
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop(true);
                            }
                          } on ApiException catch (e) {
                            setDialogState(() {
                              procesandoDialogo = false;
                              errorDialogo = e.message;
                            });
                          } catch (_) {
                            setDialogState(() {
                              procesandoDialogo = false;
                              errorDialogo = 'Error al procesar la baja lógica.';
                            });
                          }
                        }
                      : null,
                  child: const Text('Confirmar baja definitiva'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmado == true && mounted) {
      widget.sessionController.cerrarSesionTrasBaja();
      Navigator.of(context).pushNamedAndRemoveUntil(LoginScreen.routeName, (_) => false);
    }
  }

  Widget _campo(
    String etiqueta,
    TextEditingController controller, {
    TextInputType? keyboardType,
    bool obscureText = false,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    String? clave,
    String? focoId,
    Map<String, String>? erroresEnVivo,
    bool requerido = true,
    String? helperText,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    final nombreFoco = focoId ?? clave;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Focus(
          skipTraversal: true,
          onFocusChange: (focused) {
            if (nombreFoco == null) return;
            setState(() {
              if (focused) {
                _campoActivo = nombreFoco;
              } else if (_campoActivo == nombreFoco) {
                _campoActivo = null;
              }
            });
          },
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscureText,
            maxLength: maxLength,
            inputFormatters: [
              ValidacionFormatters.antiScript,
              ...?inputFormatters,
            ],
            textCapitalization: textCapitalization,
            onChanged: (_) => setState(() {
              if (clave != null) {
                _errorPerfil = null;
                _exitoPerfil = null;
              } else {
                _errorPassword = null;
                _exitoPassword = null;
              }
            }),
            decoration: InputDecoration(
              labelText: etiqueta,
              counterText: '',
            ),
          ),
        ),
        if (clave != null && erroresEnVivo != null)
          FieldLiveStatusText(
            valor: controller.text,
            error: erroresEnVivo[clave],
            requerido: requerido,
            mostrarErrorVacio: _intentoGuardarPerfil,
            activo: _campoActivo == nombreFoco,
            ayudaPendiente: helperText ?? 'dato requerido',
            ayudaValido: 'Válido',
          ),
      ],
    );
  }

  Widget _bannerMensaje(String mensaje, {required bool esError}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: esError ? Colors.red.shade50 : Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: esError ? Colors.red.shade200 : Colors.green.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            esError ? Icons.error_outline : Icons.check_circle_outline,
            color: esError ? Colors.red.shade700 : Colors.green.shade700,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mensaje,
              style: TextStyle(
                color: esError ? Colors.red.shade900 : Colors.green.shade900,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_cargandoPerfil) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorCarga != null || _perfil == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: colorScheme.error),
              const SizedBox(height: 12),
              Text(
                _errorCarga ?? 'No se pudo cargar tu perfil.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _cargarPerfil,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar consulta'),
              ),
            ],
          ),
        ),
      );
    }

    final perfil = _perfil!;
    final candidatoVivo = _construirPerfilDesdeControllers(perfil);
    final erroresEnVivo = ClienteValidacion.validarCamposBase(candidatoVivo);
    final hayCambiosPerfil = ClienteValidacion.tieneCambiosPerfil(candidatoVivo, perfil);

    final passActualTxt = _passwordActualCtrl.text;
    final passNuevaTxt = _passwordNuevaCtrl.text;
    final passConfirmarTxt = _confirmarPasswordCtrl.text;
    final errorPassActualVivo = passActualTxt.isEmpty
        ? 'Requerido'
        : (passActualTxt.trim().isEmpty || RegExp(r'\s').hasMatch(passActualTxt))
            ? 'No puede contener espacios en blanco.'
            : null;
    final errorPassNuevaVivo = passNuevaTxt.isEmpty
        ? 'Requerido'
        : ClienteValidacion.validarPassword(passNuevaTxt) != null
            ? 'Completa los requisitos de seguridad de 8 a 12 caracteres.'
            : (passActualTxt.trim().isNotEmpty && passNuevaTxt == passActualTxt)
                ? 'Debe ser distinta a tu contraseña actual.'
                : null;
    final errorPassConfirmarVivo = passConfirmarTxt.isEmpty
        ? 'Requerido'
        : passNuevaTxt != passConfirmarTxt
            ? 'Aún no coincide con la nueva contraseña.'
            : null;
    final pendientesPassword = (errorPassActualVivo != null ? 1 : 0) +
        (errorPassNuevaVivo != null ? 1 : 0) +
        (errorPassConfirmarVivo != null ? 1 : 0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: Color(0xFFD9E2E7)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Mi Perfil y Administración de Cuenta',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              BbvaClientCard(
                nombreTitular: perfil.nombreCompleto,
                correo: perfil.correo,
                plataforma: widget.sessionController.sesionActual?.plataforma ?? 'MOVIL',
                numeroCuenta: widget.sessionController.sesionActual?.numeroCuenta,
                saldoCuenta: widget.sessionController.sesionActual?.saldoCuenta,
                esEjecutivo: widget.sessionController.sesionActual?.esEjecutivo ?? false,
                cuentaActiva: perfil.activo,
                curp: perfil.curp,
                rfc: perfil.rfc,
                clienteId: perfil.id,
                saldoOculto: widget.sessionController.saldoOculto,
                onAlternarSaldoOculto: widget.sessionController.alternarSaldoOculto,
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: Color(0xFFD9E2E7)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Datos Personales y Domicilio',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 14),
                      ResponsiveFormGrid(
                        children: [
                          _campo(
                            'Primer nombre *',
                            _primerNombreCtrl,
                            clave: 'primerNombre',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 50,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.soloLetras],
                            helperText: '2 a 50 letras (solo letras)',
                          ),
                          _campo(
                            'Segundo nombre',
                            _segundoNombreCtrl,
                            clave: 'segundoNombre',
                            erroresEnVivo: erroresEnVivo,
                            requerido: false,
                            maxLength: 50,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.soloLetras],
                            helperText: '2 a 50 letras si aplica',
                          ),
                          _campo(
                            'Apellido paterno *',
                            _apellidoPaternoCtrl,
                            clave: 'apellidoPaterno',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 50,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.soloLetras],
                            helperText: '2 a 50 letras (solo letras)',
                          ),
                          _campo(
                            'Apellido materno *',
                            _apellidoMaternoCtrl,
                            clave: 'apellidoMaterno',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 50,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.soloLetras],
                            helperText: '2 a 50 letras (solo letras)',
                          ),
                          _campo(
                            'Correo electrónico *',
                            _correoCtrl,
                            clave: 'correo',
                            erroresEnVivo: erroresEnVivo,
                            keyboardType: TextInputType.emailAddress,
                            maxLength: 100,
                            inputFormatters: [ValidacionFormatters.sinEspacios],
                            helperText: 'sin espacios (6 a 100 caracteres)',
                          ),
                          _campo(
                            'Teléfono móvil (10 dígitos) *',
                            _telefonoMovilCtrl,
                            clave: 'telefonoMovil',
                            erroresEnVivo: erroresEnVivo,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            inputFormatters: [ValidacionFormatters.soloDigitos],
                            helperText: '10 dígitos numéricos sin espacios',
                          ),
                          _campo(
                            'Teléfono alternativo',
                            _telefonoAltCtrl,
                            clave: 'telefonoAlternativo',
                            erroresEnVivo: erroresEnVivo,
                            requerido: false,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            inputFormatters: [ValidacionFormatters.soloDigitos],
                            helperText: '10 dígitos distintos al móvil',
                          ),
                          _campo(
                            'Fecha de nacimiento (AAAA-MM-DD) *',
                            _fechaNacCtrl,
                            clave: 'fechaNacimiento',
                            erroresEnVivo: erroresEnVivo,
                            keyboardType: TextInputType.datetime,
                            maxLength: 10,
                            inputFormatters: [ValidacionFormatters.fechaIso],
                            helperText: 'edad válida de 18 a 120 años',
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DropdownButtonFormField<String>(
                                initialValue: _sexoSeleccionado,
                                decoration: const InputDecoration(
                                  labelText: 'Sexo *',
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'MASCULINO', child: Text('MASCULINO')),
                                  DropdownMenuItem(value: 'FEMENINO', child: Text('FEMENINO')),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _sexoSeleccionado = val;
                                      _errorPerfil = null;
                                      _exitoPerfil = null;
                                    });
                                  }
                                },
                              ),
                              FieldLiveStatusText(
                                valor: _sexoSeleccionado,
                                error: erroresEnVivo['sexo'],
                                mostrarErrorVacio: _intentoGuardarPerfil,
                                ayudaPendiente: 'selecciona sexo',
                                ayudaValido: 'Seleccionado',
                              ),
                            ],
                          ),
                          _campo(
                            'Estado civil *',
                            _estadoCivilCtrl,
                            clave: 'estadoCivil',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 30,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.soloLetras],
                            helperText: '3 a 30 letras',
                          ),
                          _campo(
                            'Nacionalidad *',
                            _nacionalidadCtrl,
                            clave: 'nacionalidad',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 40,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.soloLetras],
                            helperText: '3 a 40 letras',
                          ),
                          _campo(
                            'Ocupación *',
                            _ocupacionCtrl,
                            clave: 'ocupacion',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 80,
                            textCapitalization: TextCapitalization.sentences,
                            inputFormatters: [ValidacionFormatters.ocupacion],
                            helperText: '3 a 80 caracteres sin números',
                          ),
                          _campo(
                            'Empresa *',
                            _empresaCtrl,
                            clave: 'empresa',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 100,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.empresa],
                            helperText: '2 a 100 caracteres',
                          ),
                          _campo(
                            'Ingreso mensual (MXN) *',
                            _ingresoCtrl,
                            clave: 'ingresoMensual',
                            erroresEnVivo: erroresEnVivo,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            maxLength: 11,
                            inputFormatters: [ValidacionFormatters.decimal],
                            helperText: 'mayor a 0 y máx. 2 decimales',
                          ),
                        ],
                      ),
                      const Divider(height: 28),
                      ResponsiveFormGrid(
                        children: [
                          _campo(
                            'Calle *',
                            _calleCtrl,
                            clave: 'domicilio.calle',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 100,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.calle],
                            helperText: '3 a 100 caracteres',
                          ),
                          _campo(
                            'Número exterior *',
                            _numExtCtrl,
                            clave: 'domicilio.numeroExterior',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 20,
                            inputFormatters: [ValidacionFormatters.numeroDomicilio],
                            helperText: '1 a 20 caracteres sin espacios',
                          ),
                          _campo(
                            'Número interior',
                            _numIntCtrl,
                            clave: 'domicilio.numeroInterior',
                            erroresEnVivo: erroresEnVivo,
                            requerido: false,
                            maxLength: 20,
                            inputFormatters: [ValidacionFormatters.numeroDomicilio],
                            helperText: 'máx. 20 sin espacios',
                          ),
                          _campo(
                            'Colonia *',
                            _coloniaCtrl,
                            clave: 'domicilio.colonia',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 80,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.colonia],
                            helperText: '3 a 80 caracteres',
                          ),
                          _campo(
                            'Municipio / Alcaldía *',
                            _municipioCtrl,
                            clave: 'domicilio.municipio',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 80,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.lugar],
                            helperText: '3 a 80 letras',
                          ),
                          _campo(
                            'Estado *',
                            _estadoCtrl,
                            clave: 'domicilio.estado',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 60,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.lugar],
                            helperText: '2 a 60 letras',
                          ),
                          _campo(
                            'Código postal (5 dígitos) *',
                            _cpCtrl,
                            clave: 'domicilio.codigoPostal',
                            erroresEnVivo: erroresEnVivo,
                            keyboardType: TextInputType.number,
                            maxLength: 5,
                            inputFormatters: [ValidacionFormatters.soloDigitos],
                            helperText: '5 dígitos exactos',
                          ),
                          _campo(
                            'País *',
                            _paisCtrl,
                            clave: 'domicilio.pais',
                            erroresEnVivo: erroresEnVivo,
                            maxLength: 50,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [ValidacionFormatters.soloLetras],
                            helperText: '3 a 50 letras',
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      FormValidationSummaryBanner(
                        totalPendientes: erroresEnVivo.length,
                        sinCambios: !hayCambiosPerfil,
                        textoListo: 'Cambios válidos y listos para guardarse en tu perfil.',
                      ),
                      if (_errorPerfil != null) ...[
                        const SizedBox(height: 14),
                        _bannerMensaje(_errorPerfil!, esError: true),
                      ],
                      if (_exitoPerfil != null) ...[
                        const SizedBox(height: 14),
                        _bannerMensaje(_exitoPerfil!, esError: false),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _guardandoPerfil ? null : _guardarPerfil,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(
                          _guardandoPerfil ? 'Guardando cambios...' : 'Guardar Cambios de Perfil',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: Color(0xFFD9E2E7)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Cambiar Contraseña',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 14),
                      _campo(
                        'Contraseña actual *',
                        _passwordActualCtrl,
                        focoId: 'passActual',
                        obscureText: true,
                        maxLength: 72,
                        inputFormatters: [ValidacionFormatters.sinEspacios],
                      ),
                      FieldLiveStatusText(
                        valor: passActualTxt,
                        error: errorPassActualVivo,
                        activo: _campoActivo == 'passActual',
                        ayudaPendiente: 'ingresa tu contraseña vigente',
                        ayudaValido: 'Contraseña actual capturada',
                      ),
                      const SizedBox(height: 12),
                      _campo(
                        'Nueva contraseña *',
                        _passwordNuevaCtrl,
                        focoId: 'passNueva',
                        obscureText: true,
                        maxLength: 12,
                        inputFormatters: [ValidacionFormatters.sinEspacios],
                      ),
                      FieldLiveStatusText(
                        valor: passNuevaTxt,
                        error: errorPassNuevaVivo,
                        activo: _campoActivo == 'passNueva',
                        ayudaPendiente: '8 a 12 caracteres seguros',
                        ayudaValido: 'Nueva contraseña segura válida',
                      ),
                      const SizedBox(height: 12),
                      _campo(
                        'Confirmar nueva contraseña *',
                        _confirmarPasswordCtrl,
                        focoId: 'passConfirmar',
                        obscureText: true,
                        maxLength: 12,
                        inputFormatters: [ValidacionFormatters.sinEspacios],
                      ),
                      FieldLiveStatusText(
                        valor: passConfirmarTxt,
                        error: errorPassConfirmarVivo,
                        activo: _campoActivo == 'passConfirmar',
                        ayudaPendiente: 'repite la nueva contraseña',
                        ayudaValido: 'Confirmación idéntica',
                      ),
                      const SizedBox(height: 12),
                      PasswordLiveChecklistCard(
                        password: passNuevaTxt,
                        confirmarPassword: passConfirmarTxt,
                        passwordActualParaComparar: passActualTxt,
                        visible: _campoActivo == 'passNueva' ||
                            _campoActivo == 'passConfirmar' ||
                            passNuevaTxt.isNotEmpty ||
                            passConfirmarTxt.isNotEmpty,
                      ),
                      const SizedBox(height: 12),
                      FormValidationSummaryBanner(
                        totalPendientes: pendientesPassword,
                        textoListo: 'Contraseña nueva validada y lista para actualizarse.',
                      ),
                      if (_errorPassword != null) ...[
                        const SizedBox(height: 14),
                        _bannerMensaje(_errorPassword!, esError: true),
                      ],
                      if (_exitoPassword != null) ...[
                        const SizedBox(height: 14),
                        _bannerMensaje(_exitoPassword!, esError: false),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _guardandoPassword ? null : _cambiarPassword,
                        icon: const Icon(Icons.key_outlined),
                        label: Text(
                          _guardandoPassword ? 'Actualizando...' : 'Actualizar Contraseña',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _construirTarjetaTotp(context),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: Colors.red.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Dar de Baja Cuenta',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'La baja lógica inactiva tu usuario, tus cuentas bancarias y cierra todas tus sesiones activas en Web y Móvil.',
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _abrirModalBaja,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Dar de baja mi cuenta'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construirTarjetaTotp(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final qrBytes = _configTotp?.qrBytes;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.phonelink_lock_outlined, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Google Authenticator (2FA)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Chip(
                  label: Text(
                    _totpHabilitado ? 'Activo' : 'No vinculado',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _totpHabilitado ? Colors.green.shade800 : Colors.grey.shade700,
                    ),
                  ),
                  backgroundColor: _totpHabilitado ? Colors.green.shade50 : Colors.grey.shade100,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Usa códigos temporales de 6 dígitos desde tu teléfono además del código OTP por correo.',
            ),
            if (_errorTotp != null) ...[
              const SizedBox(height: 12),
              _bannerMensaje(_errorTotp!, esError: true),
            ],
            if (_exitoTotp != null) ...[
              const SizedBox(height: 12),
              _bannerMensaje(_exitoTotp!, esError: false),
            ],
            const SizedBox(height: 14),
            if (_totpHabilitado) ...[
              _campo(
                'Contraseña actual para desvincular *',
                _totpPasswordDesactivarCtrl,
                obscureText: true,
                maxLength: 72,
                inputFormatters: [ValidacionFormatters.sinEspacios],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade300),
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _cargandoTotp ? null : _desactivarTotp,
                icon: const Icon(Icons.link_off_rounded),
                label: Text(
                  _cargandoTotp ? 'Desactivando...' : 'Desactivar Google Authenticator',
                ),
              ),
            ] else if (_configTotp == null) ...[
              FilledButton.icon(
                onPressed: _cargandoTotp ? null : _configurarTotp,
                icon: const Icon(Icons.qr_code_2_rounded),
                label: Text(
                  _cargandoTotp ? 'Generando QR...' : 'Configurar Google Authenticator',
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  children: [
                    if (qrBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          qrBytes,
                          width: 180,
                          height: 180,
                          fit: BoxFit.contain,
                        ),
                      ),
                    const SizedBox(height: 10),
                    const Text(
                      'Clave manual (Base32):',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      _configTotp!.secretoManual,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _configTotp!.secretoManual));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Clave secreta copiada al portapapeles.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copiar clave'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _campo(
                'Código de 6 dígitos *',
                _totpCodigoCtrl,
                focoId: 'totpActivar',
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [ValidacionFormatters.soloDigitos],
              ),
              FieldLiveStatusText(
                valor: _totpCodigoCtrl.text,
                error: _totpCodigoCtrl.text.trim().isEmpty
                    ? 'Pendiente de capturar 6 dígitos'
                    : !RegExp(r'^[0-9]{6}$').hasMatch(_totpCodigoCtrl.text.trim())
                        ? 'Faltan ${6 - _totpCodigoCtrl.text.trim().length} dígitos'
                        : null,
                activo: _campoActivo == 'totpActivar',
                ayudaPendiente: '6 dígitos generados por Google Authenticator',
                ayudaValido: 'Código completo para activar',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _cargandoTotp ? null : _activarTotp,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(
                        _cargandoTotp ? 'Verificando...' : 'Confirmar y activar',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: _cargandoTotp
                        ? null
                        : () => setState(() {
                              _configTotp = null;
                              _totpCodigoCtrl.clear();
                            }),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
