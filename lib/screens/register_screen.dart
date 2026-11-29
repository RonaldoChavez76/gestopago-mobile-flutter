import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_client.dart';
import '../core/storage/secure_session_storage.dart';
import '../models/cliente_models.dart';
import '../services/cliente_service.dart';
import '../utils/input_formatters.dart';
import '../widgets/live_validation_widgets.dart';
import '../widgets/responsive_form_grid.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    this.clienteService,
    super.key,
  });

  static const routeName = '/register';

  final ClienteService? clienteService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final ClienteService _clienteService;

  bool _isPasswordObscured = true;
  bool _cargando = false;
  bool _envioEnCurso = false;
  bool _intentoEnvio = false;
  String? _errorMensaje;
  RegistroClienteResultado? _registroExitoso;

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
    _clienteService = widget.clienteService ??
        ClienteService(
          apiClient: ApiClient(sessionStorage: SecureSessionStorage()),
        );
  }

  @override
  void dispose() {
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
        _intentoEnvio = true;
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
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLength: maxLength,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          onChanged: (_) => setState(() => _errorMensaje = null),
          decoration: InputDecoration(
            labelText: etiqueta,
            hintText: hint,
            counterText: '',
            suffixIcon: suffixIcon,
          ),
        ),
        FieldLiveStatusText(
          valor: controller.text,
          error: erroresEnVivo[clave],
          requerido: requerido,
          mostrarErrorVacio: _intentoEnvio,
          ayudaPendiente: helperText ?? 'dato requerido',
          ayudaValido: 'Válido',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_registroExitoso != null) {
      final res = _registroExitoso!;
      return Scaffold(
        appBar: AppBar(title: const Text('Cuenta Registrada'), centerTitle: true),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: Color(0xFFD9E2E7)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 64,
                          color: Colors.green.shade700,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '¡Cuenta Registrada!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tu perfil y cuenta bancaria digital se crearon correctamente.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F8FA),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD9E2E7)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Correo:'),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      res.correo,
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Número de cuenta:'),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      res.numeroCuenta,
                                      textAlign: TextAlign.end,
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
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(res),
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

    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta en GestoPago'), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.person_add_alt_1_outlined,
                    size: 56,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Registro de Nuevo Cliente',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Completa tus datos personales, fiscales y domicilio para abrir tu cuenta.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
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
                            'Datos Personales e Identificación',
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
                                helperText: '3 a 50 letras (solo letras)',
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
                                helperText: '3 a 50 letras si aplica',
                              ),
                              _campo(
                                'Apellido paterno *',
                                _apellidoPaternoCtrl,
                                clave: 'apellidoPaterno',
                                erroresEnVivo: erroresEnVivo,
                                maxLength: 50,
                                textCapitalization: TextCapitalization.words,
                                inputFormatters: [ValidacionFormatters.soloLetras],
                                helperText: '3 a 50 letras (solo letras)',
                              ),
                              _campo(
                                'Apellido materno *',
                                _apellidoMaternoCtrl,
                                clave: 'apellidoMaterno',
                                erroresEnVivo: erroresEnVivo,
                                maxLength: 50,
                                textCapitalization: TextCapitalization.words,
                                inputFormatters: [ValidacionFormatters.soloLetras],
                                helperText: '3 a 50 letras (solo letras)',
                              ),
                              _campo(
                                'CURP (18 caracteres) *',
                                _curpCtrl,
                                clave: 'curp',
                                erroresEnVivo: erroresEnVivo,
                                maxLength: 18,
                                textCapitalization: TextCapitalization.characters,
                                inputFormatters: [ValidacionFormatters.curp],
                                helperText: '18 caracteres alfanuméricos sin espacios',
                              ),
                              _campo(
                                'RFC (12-13 caracteres) *',
                                _rfcCtrl,
                                clave: 'rfc',
                                erroresEnVivo: erroresEnVivo,
                                maxLength: 13,
                                textCapitalization: TextCapitalization.characters,
                                inputFormatters: [ValidacionFormatters.rfc],
                                helperText: '12 o 13 caracteres sin espacios',
                              ),
                              _campo(
                                'Fecha de nacimiento (AAAA-MM-DD) *',
                                _fechaNacCtrl,
                                clave: 'fechaNacimiento',
                                erroresEnVivo: erroresEnVivo,
                                hint: '2000-01-15',
                                keyboardType: TextInputType.datetime,
                                maxLength: 10,
                                inputFormatters: [ValidacionFormatters.fechaIso],
                                helperText: 'edad válida de 18 a 120 años',
                              ),
                              DropdownButtonFormField<String>(
                                initialValue: _sexoSeleccionado,
                                decoration: const InputDecoration(
                                  labelText: 'Sexo *',
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'MASCULINO', child: Text('MASCULINO')),
                                  DropdownMenuItem(value: 'FEMENINO', child: Text('FEMENINO')),
                                  DropdownMenuItem(value: 'OTRO', child: Text('OTRO')),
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
                              DropdownButtonFormField<String>(
                                initialValue: _estadoCivilSeleccionado,
                                decoration: const InputDecoration(
                                  labelText: 'Estado civil *',
                                ),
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
                                'Correo electrónico *',
                                _correoCtrl,
                                clave: 'correo',
                                erroresEnVivo: erroresEnVivo,
                                hint: 'correo@ejemplo.com',
                                keyboardType: TextInputType.emailAddress,
                                maxLength: 100,
                                inputFormatters: [ValidacionFormatters.sinEspacios],
                                helperText: 'correo válido sin espacios (6 a 100 caracteres)',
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
                                helperText: '10 dígitos distintos al móvil',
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
                                maxLength: 11,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                inputFormatters: [ValidacionFormatters.decimal],
                                helperText: 'importe mayor a 0 con hasta 2 decimales',
                              ),
                            ],
                          ),
                          const Divider(height: 28),
                          Text(
                            'Domicilio',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 14),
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
                                maxLength: 5,
                                keyboardType: TextInputType.number,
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
                          const Divider(height: 28),
                          Text(
                            'Contraseña de Acceso',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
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
                                helperText: '8 a 12 caracteres seguros sin espacios',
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
                          ),
                          const SizedBox(height: 12),
                          FormValidationSummaryBanner(
                            totalPendientes: erroresEnVivo.length,
                            textoListo:
                                'Todos los datos fiscales, de domicilio y contraseña están completos para registrar la cuenta.',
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
