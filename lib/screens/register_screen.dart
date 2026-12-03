import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_client.dart';
import '../core/storage/secure_session_storage.dart';
import '../models/cliente_models.dart';
import '../services/catalogo_registro_service.dart';
import '../services/cliente_service.dart';
import '../utils/input_formatters.dart';
import '../widgets/live_validation_widgets.dart';
import '../widgets/responsive_form_grid.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    this.clienteService,
    this.catalogoService,
    super.key,
  });

  static const routeName = '/register';

  final ClienteService? clienteService;
  final CatalogoRegistroService? catalogoService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

const String _valorOtraNacionalidad = '__OTRA__';
const String _valorOtraOcupacion = '__OTRA__';

class _PasoMeta {
  const _PasoMeta(this.numero, this.titulo);
  final int numero;
  final String titulo;
}

const List<_PasoMeta> _pasosRegistro = [
  _PasoMeta(1, 'Datos Personales'),
  _PasoMeta(2, 'Nacionalidad y Domicilio'),
  _PasoMeta(3, 'Contacto y Empleo'),
  _PasoMeta(4, 'Seguridad'),
];

const Map<int, List<String>> _clavesPorPaso = {
  1: [
    'primerNombre',
    'segundoNombre',
    'apellidoPaterno',
    'apellidoMaterno',
    'fechaNacimiento',
    'sexo',
    'estadoCivil',
    'curp',
    'rfc',
  ],
  2: [
    'nacionalidad',
    'domicilio.pais',
    'domicilio.codigoPostal',
    'domicilio.estado',
    'domicilio.municipio',
    'domicilio.colonia',
    'domicilio.calle',
    'domicilio.numeroExterior',
    'domicilio.numeroInterior',
  ],
  3: [
    'correo',
    'telefonoMovil',
    'telefonoAlternativo',
    'ocupacion',
    'empresa',
    'ingresoMensual',
  ],
  4: ['password', 'confirmarPassword'],
};

class _RegisterScreenState extends State<RegisterScreen> {
  late final ClienteService _clienteService;
  late final CatalogoRegistroService _catalogoService;

  int _pasoActual = 1;
  final Map<int, bool> _intentoPorPaso = {};
  String? _campoActivo;

  bool _isPasswordObscured = true;
  bool _cargando = false;
  bool _envioEnCurso = false;
  String? _errorMensaje;
  RegistroClienteResultado? _registroExitoso;

  List<EstadoMunicipiosCatalogo> _estadosCatalogo = estadosMexicoFallback;
  List<NacionalidadCatalogo> _nacionalidadesCatalogo = nacionalidadesFallback;
  List<String> _ocupacionesCatalogo = ocupacionesFallback;
  List<IngresoMensualCatalogo> _ingresosCatalogo = ingresosMensualesFallback;

  bool _usandoOtraNacionalidad = false;
  bool _usandoOtraOcupacion = false;
  bool _consultandoCp = false;
  String? _avisoCp;
  List<String> _coloniasCp = const [];
  String _ultimoCpConsultado = '';
  bool _verificandoCorreo = false;
  String? _errorCorreoDuplicado;
  String _ultimoCorreoVerificado = '';
  Timer? _debounceCorreo;
  int _correoReqSeq = 0;

  final _primerNombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _apellidoPaternoCtrl = TextEditingController();
  final _apellidoMaternoCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  final _rfcCtrl = TextEditingController();
  final _fechaNacCtrl = TextEditingController();
  String _sexoSeleccionado = 'MASCULINO';
  String _estadoCivilSeleccionado = 'Soltero';
  final _nacionalidadCtrl = TextEditingController(text: 'Mexicana');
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
  final _paisCtrl = TextEditingController(text: 'México');

  final _passwordCtrl = TextEditingController();
  final _confirmarPasswordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final defaultClient = ApiClient(sessionStorage: SecureSessionStorage());
    _clienteService = widget.clienteService ?? ClienteService(apiClient: defaultClient);
    _catalogoService =
        widget.catalogoService ?? CatalogoRegistroService(apiClient: defaultClient);
    _cargarCatalogos();
  }

  Future<void> _cargarCatalogos() async {
    final resultados = await Future.wait([
      _catalogoService.obtenerEstados(),
      _catalogoService.obtenerNacionalidades(),
      _catalogoService.obtenerOcupaciones(),
      _catalogoService.obtenerIngresosMensuales(),
    ]);
    if (!mounted) return;
    setState(() {
      final estados = resultados[0] as List<EstadoMunicipiosCatalogo>;
      final nacionalidades = resultados[1] as List<NacionalidadCatalogo>;
      final ocupaciones = resultados[2] as List<String>;
      final ingresos = resultados[3] as List<IngresoMensualCatalogo>;
      if (estados.isNotEmpty) _estadosCatalogo = estados;
      if (nacionalidades.isNotEmpty) _nacionalidadesCatalogo = nacionalidades;
      if (ocupaciones.isNotEmpty) _ocupacionesCatalogo = ocupaciones;
      if (ingresos.isNotEmpty) _ingresosCatalogo = ingresos;
    });
  }

  @override
  void dispose() {
    _debounceCorreo?.cancel();
    _primerNombreCtrl.dispose();
    _segundoNombreCtrl.dispose();
    _apellidoPaternoCtrl.dispose();
    _apellidoMaternoCtrl.dispose();
    _curpCtrl.dispose();
    _rfcCtrl.dispose();
    _fechaNacCtrl.dispose();
    _nacionalidadCtrl.dispose();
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
    _passwordCtrl.dispose();
    _confirmarPasswordCtrl.dispose();
    super.dispose();
  }

  ClientePerfil _construirPerfil() {
    return ClientePerfil(
      id: 0,
      primerNombre: _primerNombreCtrl.text,
      segundoNombre: _segundoNombreCtrl.text,
      apellidoPaterno: _apellidoPaternoCtrl.text,
      apellidoMaterno: _apellidoMaternoCtrl.text,
      fechaNacimiento: _fechaNacCtrl.text,
      curp: _curpCtrl.text,
      rfc: _rfcCtrl.text,
      sexo: _sexoSeleccionado,
      nacionalidad: _nacionalidadCtrl.text,
      estadoCivil: _estadoCivilSeleccionado,
      correo: _correoCtrl.text,
      telefonoMovil: _telefonoMovilCtrl.text,
      telefonoAlternativo: _telefonoAltCtrl.text,
      ocupacion: _ocupacionCtrl.text,
      empresa: _empresaCtrl.text,
      ingresoMensual: _ingresoCtrl.text,
      activo: true,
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

  Future<void> _consultarCodigoPostal(String cpInput) async {
    final cp = cpInput.trim();
    if (!RegExp(r'^[0-9]{5}$').hasMatch(cp)) return;
    _ultimoCpConsultado = cp;
    setState(() {
      _consultandoCp = true;
      _avisoCp = null;
    });
    final info = await _catalogoService.consultarCodigoPostal(cp);
    if (!mounted || _ultimoCpConsultado != cp) return;
    setState(() {
      _consultandoCp = false;
      if (info.encontrado) {
        _coloniasCp = info.colonias;
        if (info.pais.isNotEmpty) _paisCtrl.text = info.pais;
        if (info.estado.isNotEmpty) _estadoCtrl.text = info.estado;
        if (info.municipioSugerido.isNotEmpty) {
          _municipioCtrl.text = info.municipioSugerido;
        }
        if (_coloniaCtrl.text.trim().isEmpty && info.colonias.isNotEmpty) {
          _coloniaCtrl.text = info.colonias.first;
        }
        final partes = [info.municipioSugerido, info.estado].where((e) => e.isNotEmpty).toList();
        _avisoCp = partes.isNotEmpty
            ? 'CP $cp encontrado: ${partes.join(', ')}.'
            : 'CP $cp consultado correctamente.';
      } else {
        _coloniasCp = const [];
        _avisoCp =
            'No se encontraron sugerencias automáticas; selecciona o escribe tu domicilio manualmente.';
      }
    });
  }

  void _manejarCambioCp(String valor) {
    final cp = valor.trim();
    if (cp.length == 5 && cp != _ultimoCpConsultado) {
      _consultarCodigoPostal(cp);
    } else if (cp.length < 5) {
      setState(() {
        _coloniasCp = const [];
        _avisoCp = null;
      });
    }
  }

  List<String> _municipiosEstadoActual() {
    final buscado = _estadoCtrl.text.trim().toLowerCase();
    if (buscado.isEmpty) return const [];
    for (final item in _estadosCatalogo) {
      if (item.estado.trim().toLowerCase() == buscado) {
        return item.municipios;
      }
    }
    return const [];
  }

  Map<String, String> _erroresDelPaso(int paso, Map<String, String> todos) {
    final claves = _clavesPorPaso[paso] ?? const [];
    final filtrados = <String, String>{};
    for (final c in claves) {
      if (todos.containsKey(c)) {
        filtrados[c] = todos[c]!;
      }
    }
    return filtrados;
  }

  Future<void> _avanzarPaso(Map<String, String> erroresEnVivo) async {
    final erroresPaso = _erroresDelPaso(_pasoActual, erroresEnVivo);
    if (erroresPaso.isNotEmpty) {
      setState(() {
        _intentoPorPaso[_pasoActual] = true;
        _errorMensaje =
            'Completa o corrige ${erroresPaso.length} campos del Paso $_pasoActual antes de continuar.';
      });
      return;
    }
    if (_pasoActual == 3) {
      final correoLimpio = _correoCtrl.text.trim();
      if (_ultimoCorreoVerificado != correoLimpio.toLowerCase()) {
        setState(() => _verificandoCorreo = true);
        final res = await _catalogoService.verificarCorreoDisponible(correoLimpio);
        if (!mounted) return;
        _ultimoCorreoVerificado = correoLimpio.toLowerCase();
        setState(() {
          _verificandoCorreo = false;
          _errorCorreoDuplicado = res.disponible
              ? null
              : (res.mensaje.isNotEmpty
                  ? res.mensaje
                  : 'Este correo electrónico ya está registrado en GestoPago.');
        });
        if (!res.disponible) {
          setState(() {
            _intentoPorPaso[3] = true;
            _errorMensaje = _errorCorreoDuplicado;
          });
          return;
        }
      }
    }
    setState(() {
      _errorMensaje = null;
      _campoActivo = null;
      if (_pasoActual < 4) _pasoActual += 1;
    });
  }

  void _manejarCambioCorreo(String valor, Map<String, String> erroresBase) {
    _debounceCorreo?.cancel();
    _ultimoCorreoVerificado = '';
    setState(() {
      _errorCorreoDuplicado = null;
      _errorMensaje = null;
    });
    final limpio = valor.trim();
    if (limpio.isEmpty || ClienteValidacion.validarCorreo(limpio) != null) {
      setState(() => _verificandoCorreo = false);
      return;
    }
    final seq = ++_correoReqSeq;
    setState(() => _verificandoCorreo = true);
    _debounceCorreo = Timer(const Duration(milliseconds: 350), () async {
      final res = await _catalogoService.verificarCorreoDisponible(limpio);
      if (!mounted || seq != _correoReqSeq) return;
      _ultimoCorreoVerificado = limpio.toLowerCase();
      setState(() {
        _verificandoCorreo = false;
        _errorCorreoDuplicado = res.disponible
            ? null
            : (res.mensaje.isNotEmpty
                ? res.mensaje
                : 'Este correo electrónico ya está registrado en GestoPago.');
      });
    });
  }

  void _retrocederPaso() {
    if (_pasoActual <= 1) return;
    setState(() {
      _errorMensaje = null;
      _campoActivo = null;
      _pasoActual -= 1;
    });
  }

  Future<void> _registrarCuenta() async {
    if (_cargando || _envioEnCurso) return;

    final perfil = _construirPerfil();
    final errores = ClienteValidacion.validarCamposRegistro(
      perfil,
      password: _passwordCtrl.text,
      confirmarPassword: _confirmarPasswordCtrl.text,
    );
    if (errores.isNotEmpty) {
      setState(() {
        _intentoPorPaso[1] = true;
        _intentoPorPaso[2] = true;
        _intentoPorPaso[3] = true;
        _intentoPorPaso[4] = true;
        _errorMensaje =
            'Corrige los ${errores.length} campos con observaciones antes de registrar tu cuenta.';
      });
      return;
    }

    _envioEnCurso = true;
    setState(() {
      _cargando = true;
      _errorMensaje = null;
    });

    try {
      final resultado = await _clienteService.registrarCliente(
        RegistroClienteSolicitud(
          perfil: perfil,
          password: _passwordCtrl.text,
        ),
      );
      if (!mounted) return;
      setState(() {
        _registroExitoso = resultado;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMensaje = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMensaje = 'No fue posible completar el registro del cliente.');
    } finally {
      _envioEnCurso = false;
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  Widget _campo(
    String etiqueta,
    TextEditingController controller, {
    required String clave,
    required Map<String, String> erroresEnVivo,
    bool requerido = true,
    String? hint,
    String? helperText,
    TextInputType? keyboardType,
    bool obscureText = false,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
    Widget? suffixIcon,
    void Function(String)? onFieldChanged,
  }) {
    final intentoPaso = _intentoPorPaso[_pasoActual] ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Focus(
          skipTraversal: true,
          onFocusChange: (focused) {
            setState(() {
              if (focused) {
                _campoActivo = clave;
              } else if (_campoActivo == clave) {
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
            onChanged: (valor) {
              setState(() => _errorMensaje = null);
              onFieldChanged?.call(valor);
            },
            decoration: InputDecoration(
              labelText: etiqueta,
              hintText: hint,
              counterText: '',
              suffixIcon: suffixIcon,
            ),
          ),
        ),
        FieldLiveStatusText(
          valor: controller.text,
          error: erroresEnVivo[clave],
          requerido: requerido,
          mostrarErrorVacio: intentoPaso,
          activo: _campoActivo == clave,
          ayudaPendiente: helperText ?? 'dato requerido',
          ayudaValido: 'Válido',
        ),
      ],
    );
  }

  Widget _buildStepHeader(ColorScheme colorScheme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _pasosRegistro.map((paso) {
        final completado = paso.numero < _pasoActual;
        final enCurso = paso.numero == _pasoActual;
        final Color fondo = enCurso
            ? colorScheme.primaryContainer.withValues(alpha: 0.45)
            : completado
                ? Colors.green.shade50
                : Colors.white;
        final Color borde = enCurso
            ? colorScheme.primary
            : completado
                ? Colors.green.shade400
                : colorScheme.outlineVariant;
        return InkWell(
          onTap: completado
              ? () => setState(() {
                    _errorMensaje = null;
                    _campoActivo = null;
                    _pasoActual = paso.numero;
                  })
              : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: fondo,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borde),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (completado) ...[
                  Icon(Icons.check_circle_rounded, size: 15, color: Colors.green.shade700),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    '${paso.numero}. ${paso.titulo}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: enCurso || completado ? FontWeight.w700 : FontWeight.w500,
                      color: enCurso
                          ? colorScheme.primary
                          : completado
                              ? Colors.green.shade800
                              : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_registroExitoso != null) {
      final exito = _registroExitoso!;
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: Colors.green.shade300),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.green.shade50,
                          child: Icon(
                            Icons.check_circle_outline_rounded,
                            size: 42,
                            color: Colors.green.shade700,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          '¡Cuenta Registrada!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tu cuenta bancaria y credenciales de acceso 2FA están listas.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Correo registrado:'),
                                  Flexible(
                                    child: Text(
                                      exito.correo,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Flexible(child: Text('Número de cuenta:')),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      exito.numeroCuenta,
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context, exito),
                          child: const Text('Ir a Iniciar Sesión'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final perfilActual = _construirPerfil();
    final erroresEnVivo = ClienteValidacion.validarCamposRegistro(
      perfilActual,
      password: _passwordCtrl.text,
      confirmarPassword: _confirmarPasswordCtrl.text,
    );
    if (!erroresEnVivo.containsKey('correo') && _errorCorreoDuplicado != null) {
      erroresEnVivo['correo'] = _errorCorreoDuplicado!;
    }
    final erroresPasoActual = _erroresDelPaso(_pasoActual, erroresEnVivo);
    final intentoPasoActual = _intentoPorPaso[_pasoActual] ?? false;

    final String valorDropdownNacionalidad = _usandoOtraNacionalidad
        ? _valorOtraNacionalidad
        : _nacionalidadesCatalogo.any((n) => n.nacionalidad == _nacionalidadCtrl.text)
            ? _nacionalidadCtrl.text
            : _valorOtraNacionalidad;

    final String? valorDropdownEstado = _estadoCtrl.text.isEmpty
        ? null
        : _estadosCatalogo.any((e) => e.estado == _estadoCtrl.text)
            ? _estadoCtrl.text
            : _estadoCtrl.text;

    final String? valorDropdownOcupacion = _usandoOtraOcupacion
        ? _valorOtraOcupacion
        : _ocupacionCtrl.text.isEmpty
            ? null
            : _ocupacionesCatalogo.contains(_ocupacionCtrl.text)
                ? _ocupacionCtrl.text
                : _valorOtraOcupacion;

    final municipiosSugeridos = _municipiosEstadoActual();

    final mostrarChecklistPassword = _campoActivo == 'password' ||
        _campoActivo == 'confirmarPassword' ||
        _passwordCtrl.text.isNotEmpty ||
        _confirmarPasswordCtrl.text.isNotEmpty ||
        (_intentoPorPaso[4] ?? false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de Nuevo Cliente'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Text(
                        'Crear Cuenta en GestoPago',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Chip(
                        label: Text(
                          'Paso $_pasoActual de 4',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildStepHeader(colorScheme),
                  const SizedBox(height: 12),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_pasoActual == 1) ...[
                            Text(
                              'Paso 1: Datos Personales e Identificación',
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
                                  helperText: '2 a 50 letras (sin números)',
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
                                  helperText: '2 a 50 letras (sin números)',
                                ),
                                _campo(
                                  'Apellido materno *',
                                  _apellidoMaternoCtrl,
                                  clave: 'apellidoMaterno',
                                  erroresEnVivo: erroresEnVivo,
                                  maxLength: 50,
                                  textCapitalization: TextCapitalization.words,
                                  inputFormatters: [ValidacionFormatters.soloLetras],
                                  helperText: '2 a 50 letras (sin números)',
                                ),
                                _campo(
                                  'Fecha de nacimiento (AAAA-MM-DD) *',
                                  _fechaNacCtrl,
                                  clave: 'fechaNacimiento',
                                  erroresEnVivo: erroresEnVivo,
                                  hint: '2000-01-15',
                                  maxLength: 10,
                                  keyboardType: TextInputType.datetime,
                                  inputFormatters: [ValidacionFormatters.fechaIso],
                                  helperText: 'formato AAAA-MM-DD (mayor de 18 años)',
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Focus(
                                      skipTraversal: true,
                                      onFocusChange: (focused) {
                                        setState(() {
                                          if (focused) {
                                            _campoActivo = 'sexo';
                                          } else if (_campoActivo == 'sexo') {
                                            _campoActivo = null;
                                          }
                                        });
                                      },
                                      child: DropdownButtonFormField<String>(
                                        initialValue: _sexoSeleccionado,
                                        isExpanded: true,
                                        decoration: const InputDecoration(labelText: 'Sexo *'),
                                        items: const [
                                          DropdownMenuItem(value: 'MASCULINO', child: Text('MASCULINO')),
                                          DropdownMenuItem(value: 'FEMENINO', child: Text('FEMENINO')),
                                        ],
                                        onChanged: (val) {
                                          if (val != null) {
                                            setState(() {
                                              _sexoSeleccionado = val;
                                              _errorMensaje = null;
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                    FieldLiveStatusText(
                                      valor: _sexoSeleccionado,
                                      error: erroresEnVivo['sexo'],
                                      mostrarErrorVacio: intentoPasoActual,
                                      activo: _campoActivo == 'sexo',
                                      ayudaPendiente: 'selecciona sexo',
                                      ayudaValido: 'Seleccionado',
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Focus(
                                      skipTraversal: true,
                                      onFocusChange: (focused) {
                                        setState(() {
                                          if (focused) {
                                            _campoActivo = 'estadoCivil';
                                          } else if (_campoActivo == 'estadoCivil') {
                                            _campoActivo = null;
                                          }
                                        });
                                      },
                                      child: DropdownButtonFormField<String>(
                                        initialValue: _estadoCivilSeleccionado,
                                        isExpanded: true,
                                        decoration: const InputDecoration(labelText: 'Estado civil *'),
                                        items: const [
                                          DropdownMenuItem(value: 'Soltero', child: Text('Soltero')),
                                          DropdownMenuItem(value: 'Soltera', child: Text('Soltera')),
                                          DropdownMenuItem(value: 'Casado', child: Text('Casado')),
                                          DropdownMenuItem(value: 'Casada', child: Text('Casada')),
                                          DropdownMenuItem(value: 'Divorciado', child: Text('Divorciado')),
                                          DropdownMenuItem(value: 'Viudo', child: Text('Viudo')),
                                          DropdownMenuItem(value: 'Union libre', child: Text('Unión libre')),
                                        ],
                                        onChanged: (val) {
                                          if (val != null) {
                                            setState(() {
                                              _estadoCivilSeleccionado = val;
                                              _errorMensaje = null;
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                    FieldLiveStatusText(
                                      valor: _estadoCivilSeleccionado,
                                      error: erroresEnVivo['estadoCivil'],
                                      mostrarErrorVacio: intentoPasoActual,
                                      activo: _campoActivo == 'estadoCivil',
                                      ayudaPendiente: 'selecciona estado civil',
                                      ayudaValido: 'Seleccionado',
                                    ),
                                  ],
                                ),
                                _campo(
                                  'CURP (18 caracteres) *',
                                  _curpCtrl,
                                  clave: 'curp',
                                  erroresEnVivo: erroresEnVivo,
                                  maxLength: 18,
                                  textCapitalization: TextCapitalization.characters,
                                  inputFormatters: [
                                    ValidacionFormatters.curp,
                                  ],
                                  helperText: '18 caracteres RENAPO sin espacios',
                                ),
                                _campo(
                                  'RFC (12-13 caracteres) *',
                                  _rfcCtrl,
                                  clave: 'rfc',
                                  erroresEnVivo: erroresEnVivo,
                                  maxLength: 13,
                                  textCapitalization: TextCapitalization.characters,
                                  inputFormatters: [
                                    ValidacionFormatters.rfc,
                                  ],
                                  helperText: '12 o 13 caracteres SAT',
                                ),
                              ],
                            ),
                          ],
                          if (_pasoActual == 2) ...[
                            Text(
                              'Paso 2: Nacionalidad y Domicilio',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 14),
                            ResponsiveFormGrid(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Focus(
                                      skipTraversal: true,
                                      onFocusChange: (focused) {
                                        setState(() {
                                          if (focused) {
                                            _campoActivo = 'nacionalidad';
                                          } else if (_campoActivo == 'nacionalidad') {
                                            _campoActivo = null;
                                          }
                                        });
                                      },
                                      child: DropdownButtonFormField<String>(
                                        initialValue: valorDropdownNacionalidad,
                                        isExpanded: true,
                                        decoration: const InputDecoration(labelText: 'Nacionalidad *'),
                                        items: [
                                          ..._nacionalidadesCatalogo.map(
                                            (n) => DropdownMenuItem(
                                              value: n.nacionalidad,
                                              child: Text(
                                                n.nacionalidad,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),
                                          const DropdownMenuItem(
                                            value: _valorOtraNacionalidad,
                                            child: Text(
                                              'Otra nacionalidad',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                        onChanged: (val) {
                                          if (val == null) return;
                                          setState(() {
                                            _errorMensaje = null;
                                            if (val == _valorOtraNacionalidad) {
                                              _usandoOtraNacionalidad = true;
                                              _nacionalidadCtrl.clear();
                                            } else {
                                              _usandoOtraNacionalidad = false;
                                              _nacionalidadCtrl.text = val;
                                              final item = _nacionalidadesCatalogo.firstWhere(
                                                (n) => n.nacionalidad == val,
                                                orElse: () => const NacionalidadCatalogo(
                                                  nacionalidad: '',
                                                  pais: '',
                                                ),
                                              );
                                              if (item.pais.isNotEmpty) {
                                                _paisCtrl.text = item.pais;
                                              }
                                            }
                                          });
                                        },
                                      ),
                                    ),
                                    if (valorDropdownNacionalidad == _valorOtraNacionalidad) ...[
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: _nacionalidadCtrl,
                                        maxLength: 40,
                                        textCapitalization: TextCapitalization.words,
                                        inputFormatters: [
                                          ValidacionFormatters.antiScript,
                                          ValidacionFormatters.soloLetras,
                                        ],
                                        onChanged: (_) => setState(() => _errorMensaje = null),
                                        decoration: const InputDecoration(
                                          labelText: 'Especifica nacionalidad *',
                                          counterText: '',
                                        ),
                                      ),
                                    ],
                                    FieldLiveStatusText(
                                      valor: _nacionalidadCtrl.text,
                                      error: erroresEnVivo['nacionalidad'],
                                      mostrarErrorVacio: intentoPasoActual,
                                      activo: _campoActivo == 'nacionalidad',
                                      ayudaPendiente: 'selecciona o escribe tu nacionalidad',
                                      ayudaValido: 'Válido',
                                    ),
                                  ],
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
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _campo(
                                      'Código postal (5 dígitos) *',
                                      _cpCtrl,
                                      clave: 'domicilio.codigoPostal',
                                      erroresEnVivo: erroresEnVivo,
                                      hint: 'Ej. 37600',
                                      maxLength: 5,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [ValidacionFormatters.soloDigitos],
                                      helperText: '5 dígitos exactos',
                                      onFieldChanged: _manejarCambioCp,
                                      suffixIcon: IconButton(
                                        tooltip: 'Buscar CP',
                                        onPressed: _consultandoCp || _cpCtrl.text.trim().length != 5
                                            ? null
                                            : () => _consultarCodigoPostal(_cpCtrl.text),
                                        icon: _consultandoCp
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child: CircularProgressIndicator(strokeWidth: 2),
                                              )
                                            : const Icon(Icons.search_rounded),
                                      ),
                                    ),
                                    if (_avisoCp != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4, left: 4),
                                        child: Text(
                                          _avisoCp!,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Focus(
                                      skipTraversal: true,
                                      onFocusChange: (focused) {
                                        setState(() {
                                          if (focused) {
                                            _campoActivo = 'domicilio.estado';
                                          } else if (_campoActivo == 'domicilio.estado') {
                                            _campoActivo = null;
                                          }
                                        });
                                      },
                                      child: DropdownButtonFormField<String>(
                                        initialValue: valorDropdownEstado,
                                        isExpanded: true,
                                        decoration: const InputDecoration(labelText: 'Estado *'),
                                        hint: const Text('Selecciona un estado'),
                                        items: [
                                          if (valorDropdownEstado != null &&
                                              !_estadosCatalogo.any((e) => e.estado == valorDropdownEstado))
                                            DropdownMenuItem(
                                              value: valorDropdownEstado,
                                              child: Text(
                                                valorDropdownEstado,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ..._estadosCatalogo.map(
                                            (e) => DropdownMenuItem(
                                              value: e.estado,
                                              child: Text(
                                                e.estado,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),
                                        ],
                                        onChanged: (val) {
                                          if (val != null) {
                                            setState(() {
                                              _estadoCtrl.text = val;
                                              _errorMensaje = null;
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                    FieldLiveStatusText(
                                      valor: _estadoCtrl.text,
                                      error: erroresEnVivo['domicilio.estado'],
                                      mostrarErrorVacio: intentoPasoActual,
                                      activo: _campoActivo == 'domicilio.estado',
                                      ayudaPendiente: 'selecciona una entidad federativa',
                                      ayudaValido: 'Válido',
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _campo(
                                      'Municipio / Alcaldía *',
                                      _municipioCtrl,
                                      clave: 'domicilio.municipio',
                                      erroresEnVivo: erroresEnVivo,
                                      hint: 'Ej. San Felipe',
                                      maxLength: 80,
                                      textCapitalization: TextCapitalization.words,
                                      inputFormatters: [ValidacionFormatters.lugar],
                                      helperText: '3 a 80 letras',
                                    ),
                                    if (municipiosSugeridos.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: municipiosSugeridos.take(6).map((mun) {
                                          return ActionChip(
                                            label: Text(mun, style: const TextStyle(fontSize: 11.5)),
                                            onPressed: () => setState(() {
                                              _municipioCtrl.text = mun;
                                              _errorMensaje = null;
                                            }),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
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
                                    if (_coloniasCp.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: _coloniasCp.take(6).map((col) {
                                          return ActionChip(
                                            label: Text(col, style: const TextStyle(fontSize: 11.5)),
                                            onPressed: () => setState(() {
                                              _coloniaCtrl.text = col;
                                              _errorMensaje = null;
                                            }),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ],
                                ),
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
                              ],
                            ),
                          ],
                          if (_pasoActual == 3) ...[
                            Text(
                              'Paso 3: Contacto y Empleo',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 14),
                            ResponsiveFormGrid(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _campo(
                                      'Correo electrónico *',
                                      _correoCtrl,
                                      clave: 'correo',
                                      erroresEnVivo: erroresEnVivo,
                                      maxLength: 100,
                                      keyboardType: TextInputType.emailAddress,
                                      inputFormatters: [ValidacionFormatters.sinEspacios],
                                      helperText: 'correo válido sin espacios (6-100)',
                                      onFieldChanged: (val) => _manejarCambioCorreo(val, erroresEnVivo),
                                    ),
                                    if (_verificandoCorreo)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4, left: 4),
                                        child: Text(
                                          'Verificando disponibilidad del correo...',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                _campo(
                                  'Teléfono móvil (10 dígitos) *',
                                  _telefonoMovilCtrl,
                                  clave: 'telefonoMovil',
                                  erroresEnVivo: erroresEnVivo,
                                  maxLength: 10,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [ValidacionFormatters.soloDigitos],
                                  helperText: '10 dígitos numéricos sin espacios',
                                ),
                                _campo(
                                  'Teléfono alternativo',
                                  _telefonoAltCtrl,
                                  clave: 'telefonoAlternativo',
                                  erroresEnVivo: erroresEnVivo,
                                  requerido: false,
                                  maxLength: 10,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [ValidacionFormatters.soloDigitos],
                                  helperText: '10 dígitos distinto al móvil',
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Focus(
                                      skipTraversal: true,
                                      onFocusChange: (focused) {
                                        setState(() {
                                          if (focused) {
                                            _campoActivo = 'ocupacion';
                                          } else if (_campoActivo == 'ocupacion') {
                                            _campoActivo = null;
                                          }
                                        });
                                      },
                                      child: DropdownButtonFormField<String>(
                                        initialValue: valorDropdownOcupacion,
                                        isExpanded: true,
                                        decoration: const InputDecoration(labelText: 'Ocupación *'),
                                        hint: const Text('Selecciona una ocupación'),
                                        items: [
                                          ..._ocupacionesCatalogo.map(
                                            (o) => DropdownMenuItem(
                                              value: o,
                                              child: Text(o, overflow: TextOverflow.ellipsis),
                                            ),
                                          ),
                                          const DropdownMenuItem(
                                            value: _valorOtraOcupacion,
                                            child: Text(
                                              'Otra ocupación',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                        onChanged: (val) {
                                          if (val == null) return;
                                          setState(() {
                                            _errorMensaje = null;
                                            if (val == _valorOtraOcupacion) {
                                              _usandoOtraOcupacion = true;
                                              _ocupacionCtrl.clear();
                                            } else {
                                              _usandoOtraOcupacion = false;
                                              _ocupacionCtrl.text = val;
                                            }
                                          });
                                        },
                                      ),
                                    ),
                                    if (valorDropdownOcupacion == _valorOtraOcupacion) ...[
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: _ocupacionCtrl,
                                        maxLength: 80,
                                        textCapitalization: TextCapitalization.words,
                                        inputFormatters: [
                                          ValidacionFormatters.antiScript,
                                          ValidacionFormatters.ocupacion,
                                        ],
                                        onChanged: (_) => setState(() => _errorMensaje = null),
                                        decoration: const InputDecoration(
                                          labelText: 'Especifica tu ocupación *',
                                          counterText: '',
                                        ),
                                      ),
                                    ],
                                    FieldLiveStatusText(
                                      valor: _ocupacionCtrl.text,
                                      error: erroresEnVivo['ocupacion'],
                                      mostrarErrorVacio: intentoPasoActual,
                                      activo: _campoActivo == 'ocupacion',
                                      ayudaPendiente: 'selecciona o escribe tu ocupación',
                                      ayudaValido: 'Válido',
                                    ),
                                  ],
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
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Focus(
                                      skipTraversal: true,
                                      onFocusChange: (focused) {
                                        setState(() {
                                          if (focused) {
                                            _campoActivo = 'ingresoMensual';
                                          } else if (_campoActivo == 'ingresoMensual') {
                                            _campoActivo = null;
                                          }
                                        });
                                      },
                                      child: DropdownButtonFormField<String>(
                                        initialValue: _ingresosCatalogo.any(
                                          (item) => item.valor == _ingresoCtrl.text.trim(),
                                        )
                                            ? _ingresoCtrl.text.trim()
                                            : null,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Ingreso mensual (MXN) *',
                                        ),
                                        hint: const Text('Selecciona tu ingreso mensual'),
                                        items: _ingresosCatalogo
                                            .map(
                                              (item) => DropdownMenuItem(
                                                value: item.valor,
                                                child: Text(
                                                  item.etiqueta,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (val) {
                                          if (val == null) return;
                                          setState(() {
                                            _errorMensaje = null;
                                            _ingresoCtrl.text = val;
                                          });
                                        },
                                      ),
                                    ),
                                    FieldLiveStatusText(
                                      valor: _ingresoCtrl.text,
                                      error: erroresEnVivo['ingresoMensual'],
                                      mostrarErrorVacio: intentoPasoActual,
                                      activo: _campoActivo == 'ingresoMensual',
                                      ayudaPendiente: 'selecciona tu rango de ingreso mensual',
                                      ayudaValido: 'Válido',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                          if (_pasoActual == 4) ...[
                            Text(
                              'Paso 4: Contraseña de Acceso y Confirmación',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: colorScheme.outlineVariant),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Titular: ${[_primerNombreCtrl.text, _segundoNombreCtrl.text, _apellidoPaternoCtrl.text, _apellidoMaternoCtrl.text].where((v) => v.trim().isNotEmpty).join(' ')}',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Nacionalidad: ${_nacionalidadCtrl.text} | Domicilio: ${_municipioCtrl.text}, ${_estadoCtrl.text} (CP ${_cpCtrl.text})',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Empleo: ${_ocupacionCtrl.text} | Correo: ${_correoCtrl.text}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            ResponsiveFormGrid(
                              children: [
                                _campo(
                                  'Contraseña *',
                                  _passwordCtrl,
                                  clave: 'password',
                                  erroresEnVivo: erroresEnVivo,
                                  obscureText: _isPasswordObscured,
                                  maxLength: 12,
                                  inputFormatters: [ValidacionFormatters.sinEspacios],
                                  helperText: '8 a 12 caracteres seguros',
                                  suffixIcon: IconButton(
                                    onPressed: () =>
                                        setState(() => _isPasswordObscured = !_isPasswordObscured),
                                    icon: Icon(
                                      _isPasswordObscured
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                _campo(
                                  'Confirmar contraseña *',
                                  _confirmarPasswordCtrl,
                                  clave: 'confirmarPassword',
                                  erroresEnVivo: erroresEnVivo,
                                  obscureText: _isPasswordObscured,
                                  maxLength: 12,
                                  inputFormatters: [ValidacionFormatters.sinEspacios],
                                  helperText: 'repite exactamente la contraseña',
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            PasswordLiveChecklistCard(
                              password: _passwordCtrl.text,
                              confirmarPassword: _confirmarPasswordCtrl.text,
                              visible: mostrarChecklistPassword,
                            ),
                          ],
                          const SizedBox(height: 12),
                          FormValidationSummaryBanner(
                            totalPendientes: erroresPasoActual.length,
                            textoListo: _pasoActual < 4
                                ? 'Paso $_pasoActual completo. Pulsa Siguiente para continuar.'
                                : 'Todos los datos fiscales, de domicilio y contraseña están completos para registrar la cuenta.',
                          ),
                          if (_errorMensaje != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _errorMensaje!,
                                style: TextStyle(color: colorScheme.onErrorContainer),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: 10,
                            spacing: 10,
                            children: [
                              if (_pasoActual > 1)
                                OutlinedButton.icon(
                                  onPressed: _cargando ? null : _retrocederPaso,
                                  icon: const Icon(Icons.arrow_back_rounded),
                                  label: const Text('Anterior'),
                                )
                              else
                                const SizedBox.shrink(),
                              if (_pasoActual < 4)
                                ElevatedButton.icon(
                                  onPressed: _verificandoCorreo ? null : () => _avanzarPaso(erroresEnVivo),
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                  label: const Text('Siguiente'),
                                )
                              else
                                ElevatedButton.icon(
                                  onPressed: _cargando ? null : _registrarCuenta,
                                  icon: _cargando
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.person_add_outlined),
                                  label: Text(_cargando ? 'Creando cuenta...' : 'Registrar Cuenta'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Ya tengo una cuenta. Volver al Login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
