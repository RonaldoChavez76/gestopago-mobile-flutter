import 'dart:convert';
import 'dart:typed_data';

class ConflictoSesion {
  const ConflictoSesion({
    required this.sesionActivaExistente,
    required this.plataformaActiva,
    required this.accionRequerida,
    this.fechaInicio,
    this.fechaExpiracion,
  });

  final bool sesionActivaExistente;
  final String plataformaActiva;
  final String? fechaInicio;
  final String? fechaExpiracion;
  final String accionRequerida;

  factory ConflictoSesion.fromJson(Map<String, dynamic> json) {
    return ConflictoSesion(
      sesionActivaExistente: json['sesionActivaExistente'] as bool? ?? true,
      plataformaActiva: (json['plataformaActiva'] ?? 'OTRO DISPOSITIVO').toString(),
      fechaInicio: json['fechaInicio']?.toString(),
      fechaExpiracion: json['fechaExpiracion']?.toString(),
      accionRequerida: (json['accionRequerida'] ??
              'Ya existe una sesión activa en otra plataforma. ¿Deseas cerrarla para continuar?')
          .toString(),
    );
  }
}

class Login2faChallenge {
  const Login2faChallenge({
    required this.requiere2FA,
    required this.correo,
    required this.numeroCuenta,
    required this.plataforma,
    required this.codigoOtp,
    required this.expiraEnSegundos,
    required this.mensaje,
    this.correoEnviado,
    this.correoDestinoEnmascarado,
    this.metodosDisponibles = const ['EMAIL'],
    this.metodoRecomendado = 'EMAIL',
    this.totpHabilitado = false,
  });

  final bool requiere2FA;
  final String correo;
  final String numeroCuenta;
  final String plataforma;
  final String codigoOtp;
  final int expiraEnSegundos;
  final String mensaje;
  final bool? correoEnviado;
  final String? correoDestinoEnmascarado;
  final List<String> metodosDisponibles;
  final String metodoRecomendado;
  final bool totpHabilitado;

  factory Login2faChallenge.fromJson(Map<String, dynamic> json) {
    final metodosRaw = (json['metodosDisponibles'] as List<dynamic>?)
            ?.map((e) => e.toString().trim().toUpperCase())
            .where((e) => e == 'EMAIL' || e == 'TOTP')
            .toList() ??
        <String>[];
    final totpActivo = json['totpHabilitado'] is bool
        ? json['totpHabilitado'] as bool
        : metodosRaw.contains('TOTP');
    final metodos = metodosRaw.isNotEmpty
        ? metodosRaw
        : (totpActivo ? const ['TOTP', 'EMAIL'] : const ['EMAIL']);
    final recomendadoRaw = json['metodoRecomendado']?.toString().trim().toUpperCase();
    final recomendado = (recomendadoRaw == 'TOTP' || recomendadoRaw == 'EMAIL')
        ? recomendadoRaw!
        : (totpActivo ? 'TOTP' : 'EMAIL');

    return Login2faChallenge(
      requiere2FA: json['requiere2FA'] as bool? ?? true,
      correo: (json['correo'] ?? '').toString(),
      numeroCuenta: (json['numeroCuenta'] ?? '').toString(),
      plataforma: (json['plataforma'] ?? 'WEB').toString(),
      codigoOtp: (json['codigoOtp'] ?? '').toString(),
      expiraEnSegundos: (json['expiraEnSegundos'] as num?)?.toInt() ?? 300,
      mensaje: (json['mensaje'] ?? 'Ingresa el código de verificación de 6 dígitos.').toString(),
      correoEnviado: json['correoEnviado'] as bool?,
      correoDestinoEnmascarado: json['correoDestinoEnmascarado']?.toString(),
      metodosDisponibles: metodos,
      metodoRecomendado: recomendado,
      totpHabilitado: totpActivo,
    );
  }
}

class TotpEstado {
  const TotpEstado({
    required this.habilitado,
    this.correo,
  });

  final bool habilitado;
  final String? correo;

  factory TotpEstado.fromJson(Map<String, dynamic> json) {
    return TotpEstado(
      habilitado: json['habilitado'] as bool? ?? false,
      correo: json['correo']?.toString(),
    );
  }
}

class TotpConfiguracion {
  const TotpConfiguracion({
    required this.secretoManual,
    required this.otpauthUri,
    required this.qrDataUri,
    required this.emisor,
    required this.cuenta,
  });

  final String secretoManual;
  final String otpauthUri;
  final String qrDataUri;
  final String emisor;
  final String cuenta;

  Uint8List? get qrBytes {
    final idx = qrDataUri.indexOf('base64,');
    if (idx < 0) return null;
    try {
      return base64Decode(qrDataUri.substring(idx + 7).trim());
    } catch (_) {
      return null;
    }
  }

  factory TotpConfiguracion.fromJson(Map<String, dynamic> json) {
    return TotpConfiguracion(
      secretoManual: (json['secretoManual'] ?? '').toString(),
      otpauthUri: (json['otpauthUri'] ?? '').toString(),
      qrDataUri: (json['qrDataUri'] ?? '').toString(),
      emisor: (json['emisor'] ?? 'GestoPago Digital').toString(),
      cuenta: (json['cuenta'] ?? '').toString(),
    );
  }
}

class UserSession {
  const UserSession({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
    required this.plataforma,
    required this.correo,
    this.rol = 'CLIENTE',
    this.cuentaActiva = true,
    this.expiresAt,
    this.sessionId,
    this.usuarioId,
    this.clienteId,
    this.nombreCliente,
    this.numeroCuenta,
    this.saldoCuenta,
  });

  final String accessToken;
  final String tokenType;
  final int expiresIn;
  final DateTime? expiresAt;
  final String? sessionId;
  final String plataforma;
  final String rol;
  final bool cuentaActiva;
  final int? usuarioId;
  final int? clienteId;
  final String? nombreCliente;
  final String correo;
  final String? numeroCuenta;
  final double? saldoCuenta;

  static String normalizarRol(dynamic valor) {
    final limpio = (valor?.toString() ?? '').trim().toUpperCase();
    return limpio == 'EJECUTIVO' ? 'EJECUTIVO' : 'CLIENTE';
  }

  bool get esEjecutivo => rol.trim().toUpperCase() == 'EJECUTIVO';

  bool get haExpiradoLocalmente {
    if (expiresAt == null) return false;
    return DateTime.now().toUtc().isAfter(expiresAt!);
  }

  UserSession copyWith({
    String? rol,
    bool? cuentaActiva,
    int? usuarioId,
    int? clienteId,
    double? saldoCuenta,
    String? numeroCuenta,
    String? nombreCliente,
    String? correo,
  }) {
    return UserSession(
      accessToken: accessToken,
      tokenType: tokenType,
      expiresIn: expiresIn,
      expiresAt: expiresAt,
      sessionId: sessionId,
      plataforma: plataforma,
      rol: rol ?? this.rol,
      cuentaActiva: cuentaActiva ?? this.cuentaActiva,
      usuarioId: usuarioId ?? this.usuarioId,
      clienteId: clienteId ?? this.clienteId,
      nombreCliente: nombreCliente ?? this.nombreCliente,
      correo: correo ?? this.correo,
      numeroCuenta: numeroCuenta ?? this.numeroCuenta,
      saldoCuenta: saldoCuenta ?? this.saldoCuenta,
    );
  }

  factory UserSession.fromJson(Map<String, dynamic> json, {String correoFallback = ''}) {
    DateTime? parsedExpiresAt;
    if (json['expiresAt'] != null) {
      parsedExpiresAt = DateTime.tryParse(json['expiresAt'].toString())?.toUtc();
    }
    return UserSession(
      accessToken: (json['accessToken'] ?? '').toString(),
      tokenType: (json['tokenType'] ?? 'Bearer').toString(),
      expiresIn: (json['expiresIn'] as num?)?.toInt() ?? 900,
      expiresAt: parsedExpiresAt,
      sessionId: json['sessionId']?.toString(),
      plataforma: (json['plataforma'] ?? 'WEB').toString(),
      rol: normalizarRol(json['rol']),
      cuentaActiva: json['cuentaActiva'] is bool ? json['cuentaActiva'] as bool : true,
      usuarioId: (json['usuarioId'] as num?)?.toInt(),
      clienteId: (json['clienteId'] as num?)?.toInt(),
      nombreCliente: json['nombreCliente']?.toString(),
      correo: (json['correo'] ?? correoFallback).toString(),
      numeroCuenta: json['numeroCuenta']?.toString(),
      saldoCuenta: (json['saldoCuenta'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accessToken': accessToken,
      'tokenType': tokenType,
      'expiresIn': expiresIn,
      'expiresAt': expiresAt?.toIso8601String(),
      'sessionId': sessionId,
      'rol': rol,
      'cuentaActiva': cuentaActiva,
      'usuarioId': usuarioId,
      'plataforma': plataforma,
      'clienteId': clienteId,
      'nombreCliente': nombreCliente,
      'correo': correo,
      'numeroCuenta': numeroCuenta,
      'saldoCuenta': saldoCuenta,
    };
  }
}

