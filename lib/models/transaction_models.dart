enum EstadoCompraResultado {
  exitosa,
  rechazada,
  pendiente,
  errorComunicacion,
}

class PurchaseTransactionResult {
  const PurchaseTransactionResult({
    required this.upc,
    required this.tipoOperacion,
    required this.exitoso,
    required this.estadoRaw,
    required this.estadoVisual,
    required this.mensaje,
    required this.monto,
    this.idProducto,
    this.idServicio,
    this.nombreProducto,
    this.codigo,
    this.motivoRechazo,
    this.idTx,
    this.numAutorizacion,
    this.comision,
    this.fecha,
    this.telefono,
    this.referencia,
    this.pin,
    this.legend,
    this.numeroCuenta,
    this.nuevoSaldoCuenta,
    this.fechaRegistro,
    this.ticketEnviadoPorCorreo = false,
  });

  final String upc;
  final String tipoOperacion;
  final int? idProducto;
  final int? idServicio;
  final String? nombreProducto;
  final bool exitoso;
  final String estadoRaw;
  final EstadoCompraResultado estadoVisual;
  final String? codigo;
  final String mensaje;
  final String? motivoRechazo;
  final String? idTx;
  final String? numAutorizacion;
  final double monto;
  final String? comision;
  final String? fecha;
  final String? telefono;
  final String? referencia;
  final String? pin;
  final String? legend;
  final String? numeroCuenta;
  final double? nuevoSaldoCuenta;
  final String? fechaRegistro;
  final bool ticketEnviadoPorCorreo;

  String get fechaMostrar {
    if (fecha != null && fecha!.trim().isNotEmpty) return fecha!;
    if (fechaRegistro != null && fechaRegistro!.trim().isNotEmpty) {
      return fechaRegistro!.replaceFirst('T', ' ').split('.').first;
    }
    return DateTime.now().toIso8601String().replaceFirst('T', ' ').split('.').first;
  }

  String get destinoMostrar {
    if (referencia != null && referencia!.trim().isNotEmpty) {
      return referencia!;
    }
    return telefono ?? '-';
  }

  static bool esTextoRechazoAmbiguo(String? texto) {
    if (texto == null || texto.trim().isEmpty) return true;
    final norm = texto.trim().toLowerCase();
    return norm == 'origen valido' ||
        norm == 'origen válido' ||
        norm == 'servicio no asignado' ||
        norm == 'operación procesada' ||
        norm == 'operacion procesada' ||
        norm == 'error' ||
        norm == 'rechazada' ||
        norm.contains('validationcompleted=false') ||
        norm.contains('isvalid=false') ||
        norm.contains('validips=') ||
        norm == 'rechazo de gestopago (código 55): origen valido' ||
        norm == 'rechazo de gestopago (código 55): origen válido' ||
        norm == 'rechazo de gestopago (código 44): servicio no asignado';
  }

  static String traducirMotivoRechazoGestoPago({
    String? codigo,
    String? mensajeRaw,
    String? motivoRaw,
    String? numAutorizacion,
    int? idProducto,
    int? idServicio,
  }) {
    if (motivoRaw != null && !esTextoRechazoAmbiguo(motivoRaw)) {
      return motivoRaw.trim();
    }

    final cod = (codigo ?? '').trim();
    final msg = (mensajeRaw ?? '').trim();
    final auth = (numAutorizacion ?? '').trim().isEmpty ? '-1' : numAutorizacion!.trim();
    final msgAmbiguo = esTextoRechazoAmbiguo(msg);
    final servicioIgualProducto =
        idProducto != null && idServicio != null && idProducto > 0 && idProducto == idServicio;

    if (cod == '55') {
      var detalle = (!msgAmbiguo && msg.toLowerCase().contains('ip origen'))
          ? 'Rechazo de GestoPago (código 55 - IP de origen no autorizada): $msg. La dirección IP pública del servidor debe registrarse en la lista blanca del distribuidor GestoPago. No se realizó ningún cargo a tu cuenta.'
          : "Rechazo de GestoPago (código 55 - IP de origen no autorizada): Aunque el portal devolvió 'Origen Valido', el código 55 con autorización $auth indica que la dirección IP pública actual del servidor no está autorizada en la lista blanca del distribuidor GestoPago. No se realizó ningún cargo a tu cuenta.";
      if (servicioIgualProducto) {
        detalle =
            '$detalle Adicionalmente, el identificador de servicio coincidía con el ID de producto ($idProducto).';
      }
      return detalle;
    }

    if ((cod == '05' || cod == '5') && msgAmbiguo) {
      return 'Rechazo de GestoPago (código 05 - Dispositivo o IP no autorizados): La dirección IP pública desde donde se envió la operación no está dada de alta para el dispositivo del distribuidor en GestoPago. No se realizó ningún cargo a tu cuenta.';
    }

    if (cod == '44') {
      final sufijo = (idServicio != null && idServicio > 0) ? ' (ID servicio $idServicio)' : '';
      return 'Rechazo de GestoPago (código 44 - Servicio no asignado al distribuidor): El servicio solicitado$sufijo no está habilitado en el contrato del distribuidor GestoPago o el identificador de servicio no corresponde a un proveedor activo. No se realizó ningún cargo a tu cuenta.';
    }

    if (cod == '02' && msgAmbiguo) {
      return 'Rechazo de GestoPago (código 02 - Saldo insuficiente en bolsa del distribuidor): La cuenta maestra del comercio en GestoPago no dispone de saldo prepago suficiente para completar la venta. Tu cuenta bancaria no sufrió ningún cargo.';
    }

    if (cod == '06' && msgAmbiguo) {
      return 'Operación duplicada en GestoPago (código 06): Esta recarga o pago de servicio ya fue procesado recientemente. Espera 15 minutos antes de reintentar.';
    }

    if (cod == '70') {
      return 'Operación no aplicada en GestoPago (código 70): El proveedor confirmó que la transacción no fue registrada; no se efectuó ningún cargo.';
    }

    if (cod == '82' && msgAmbiguo) {
      return 'Tiempo de espera agotado con el operador (código 82): El proveedor externo superó los 62 segundos sin confirmar la operación.';
    }

    if (!msgAmbiguo) {
      return msg;
    }

    if (cod.isNotEmpty) {
      return 'Rechazo de GestoPago (código $cod): El proveedor externo rechazó la operación (autorización $auth) sin aplicar ningún cargo a tu cuenta.';
    }

    return 'La operación fue rechazada sin aplicar ningún cargo a tu cuenta.';
  }

  factory PurchaseTransactionResult.fromJson(
    Map<String, dynamic> json, {
    String? nombreProductoFallback,
    int? idProductoFallback,
    int? idServicioFallback,
  }) {
    final estadoStr = (json['estado'] ?? '').toString().toUpperCase();
    final exitosoFlag = json['exitoso'] as bool? ?? (estadoStr == 'EXITOSA');
    final montoVal = (json['monto'] as num?)?.toDouble() ?? 0.0;

    final EstadoCompraResultado visual;
    if (exitosoFlag || estadoStr == 'EXITOSA') {
      visual = EstadoCompraResultado.exitosa;
    } else if (estadoStr == 'TIMEOUT' || estadoStr == 'PENDIENTE') {
      visual = EstadoCompraResultado.pendiente;
    } else if (estadoStr == 'RECHAZADA' || estadoStr == 'DUPLICADA') {
      visual = EstadoCompraResultado.rechazada;
    } else {
      visual = EstadoCompraResultado.errorComunicacion;
    }

    final idProd = (json['idProducto'] as num?)?.toInt() ?? idProductoFallback;
    final idServ = (json['idServicio'] as num?)?.toInt() ?? idServicioFallback;
    final codigo = json['codigo']?.toString();
    final numAutorizacion = json['numAutorizacion']?.toString();
    final mensajeRaw = json['mensaje']?.toString();
    final motivoRaw = json['motivoRechazo']?.toString().trim();
    final esExitosa = visual == EstadoCompraResultado.exitosa;

    final motivoEnriquecido = esExitosa
        ? null
        : traducirMotivoRechazoGestoPago(
            codigo: codigo,
            mensajeRaw: mensajeRaw,
            motivoRaw: motivoRaw,
            numAutorizacion: numAutorizacion,
            idProducto: idProd,
            idServicio: idServ,
          );

    final mensajeFinal = esExitosa
        ? (mensajeRaw ?? 'Operación procesada')
        : (!esTextoRechazoAmbiguo(mensajeRaw)
            ? mensajeRaw!
            : (motivoEnriquecido ?? mensajeRaw ?? 'Operación rechazada'));

    return PurchaseTransactionResult(
      upc: (json['upc'] ?? 'SIN-UPC').toString(),
      tipoOperacion: (json['tipoOperacion'] ?? 'RECARGA').toString(),
      idProducto: idProd,
      idServicio: idServ,
      nombreProducto: (json['nombreProducto'] ?? nombreProductoFallback)?.toString(),
      exitoso: esExitosa,
      estadoRaw: estadoStr.isEmpty ? 'DESCONOCIDO' : estadoStr,
      estadoVisual: visual,
      codigo: codigo,
      mensaje: mensajeFinal,
      motivoRechazo: motivoEnriquecido,
      idTx: json['idTx']?.toString(),
      numAutorizacion: numAutorizacion,
      monto: montoVal,
      comision: (json['comisionFormateada'] ?? json['comision'])?.toString(),
      fecha: json['fecha']?.toString(),
      telefono: json['telefono']?.toString(),
      referencia: json['referencia']?.toString(),
      pin: json['pin']?.toString(),
      legend: json['legend']?.toString(),
      numeroCuenta: json['numeroCuenta']?.toString(),
      nuevoSaldoCuenta:
          (json['nuevoSaldoCuenta'] as num?)?.toDouble() ??
          (json['saldoCliente'] as num?)?.toDouble(),
      fechaRegistro: json['fechaRegistro']?.toString(),
      ticketEnviadoPorCorreo: json['ticketEnviadoPorCorreo'] == true,
    );
  }
}
