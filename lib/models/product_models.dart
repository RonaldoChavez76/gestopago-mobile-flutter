class CatalogProduct {
  const CatalogProduct({
    required this.idProducto,
    required this.idServicio,
    required this.nombre,
    required this.servicio,
    required this.categoria,
    required this.tipoFront,
    required this.precio,
    required this.disponible,
    required this.descripcion,
    this.tipoReferencia,
    this.logoUrl,
  });

  static const String logoBaseUrl =
      'https://gestopago.portalventas.net/sistema/images/gestopago/servicios';

  static const Set<int> _idsServicioLogoVerificados = {
    56, 71, 76, 79, 107, 108, 116, 128, 133, 166, 178, 187,
  };

  static const Set<int> _productosAtt = {
    577, 298, 299, 300, 301, 302, 495, 496, 578, 398, 272,
  };

  static const Set<int> _productosTelcel = {
    582, 403, 404, 405, 406, 407, 408, 409, 410, 7222,
    20246, 20247, 20302, 20303, 20304, 20305, 20319, 20320,
    20321, 20322, 20323, 20324, 20325, 20326, 20327, 20328,
    20329, 20330, 20331, 20332, 20333, 20334, 20335, 20336,
    20337, 20338, 20339, 20340, 20341, 20342, 20349, 18723,
    18467, 19598, 19599, 19600, 19602, 19603, 18841, 18842,
    638, 639, 640, 641, 642, 643, 644, 5760, 7219,
    543, 544, 545, 546, 547, 548, 552, 7033,
    19721, 19722, 19723, 5880, 6671, 5878, 6668,
  };

  static const Set<int> _productosUnefon = {
    579, 306, 307, 308, 309, 310, 499, 500, 580,
  };

  static const Set<int> _productosMovistar = {
    373, 374, 375, 376, 377, 378, 379, 380,
    381, 382, 383, 384, 385, 386, 387, 388,
    5874, 217,
  };

  static const Set<int> _productosAppStore = {12718, 12721, 12724, 12727, 12730};
  static const Set<int> _productosAmazon = {200, 7513, 7516, 7519, 7522, 530, 9978, 9981};
  static const Set<int> _productosNetflix = {7030, 10364, 10331, 7459, 10334, 533};
  static const Set<int> _productosCfe = {597, 7357};
  static const Set<int> _productosTelmex = {271, 7270};
  static const Set<int> _productosIzzi = {205, 520};
  static const Set<int> _productosPillofon = {19137, 9840, 9843, 9846, 9849, 9852, 9855, 18126};
  static const Set<int> _productosCinepolis = {
    5896, 5907, 6433, 6436, 5898, 487, 469, 486, 488, 19387,
    5950, 18867, 5949, 5900, 6251, 6248, 18866, 6722, 6245,
    6242, 5912, 5913, 5914, 5915, 17242,
  };
  static const Set<int> _productosCinemex = {
    5276, 5269, 5270, 19639, 19640, 19641, 19642, 19643,
    12658, 12751, 12661, 12754, 12664, 12667, 12121, 12223, 12226,
  };
  static const Set<int> _productosXbox = {
    6046, 6047, 6048, 6049, 6050, 6051, 6052, 19821, 19822, 6680, 6683, 6403, 6406,
  };
  static const Set<int> _productosKrispy = {460, 7210, 7213, 7216, 18035, 19386};

  final int idProducto;
  final int idServicio;
  final String nombre;
  final String servicio;
  final String categoria;
  final String tipoFront;
  final double precio;
  final bool disponible;
  final String descripcion;
  final String? tipoReferencia;
  final String? logoUrl;

  bool get esRecarga => tipoFront == '1' || categoria == 'Recargas Telefónicas';

  static String? construirLogoUrl(int idServicio) {
    if (idServicio <= 0) {
      return null;
    }
    return '$logoBaseUrl/$idServicio.png';
  }

  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    final rawIdProd = json['idProducto'] ?? json['productId'] ?? json['id'] ?? '0';
    final rawIdServ = json['idServicio'];
    final idProd = int.tryParse(rawIdProd.toString()) ?? 0;
    final nombre = (json['producto'] ?? json['name'] ?? 'Producto #$idProd').toString().trim();

    final servicioJson = json['servicio']?.toString().trim();
    final servicioRaw = (servicioJson != null && servicioJson.isNotEmpty)
        ? servicioJson
        : _inferirMarcaServicio(nombre, idProd);

    final parsedIdServ = rawIdServ == null ? null : int.tryParse(rawIdServ.toString());
    final idServVerificado = _inferirIdServicioVerificado(nombre, servicioRaw, idProd);
    final idServ = (parsedIdServ != null && parsedIdServ > 0)
        ? parsedIdServ
        : _inferirIdServicioOperacion(nombre, servicioRaw, idProd);

    final precioRaw = json['precio'] ?? json['price'] ?? 0;
    final precio = precioRaw is num
        ? precioRaw.toDouble()
        : (double.tryParse(precioRaw.toString()) ?? 0.0);

    final tipoFrontRaw = json['tipoFront']?.toString().trim();
    final categoria = _clasificarCategoria(nombre, servicioRaw, tipoFrontRaw);
    final tipoFront = (tipoFrontRaw != null && tipoFrontRaw.isNotEmpty)
        ? tipoFrontRaw
        : (categoria == 'Recargas Telefónicas' ? '1' : '2');
    final activo = json['active'] as bool? ?? true;
    final legend = json['legend']?.toString().trim();
    final descripcion = (legend != null && legend.isNotEmpty)
        ? legend
        : _construirDescripcion(nombre, servicioRaw, categoria, precio);
    final logoUrl = _resolverLogoUrlSeguro(
      json['logoUrl'],
      parsedIdServ,
      idServVerificado,
      idProd,
    );

    return CatalogProduct(
      idProducto: idProd,
      idServicio: idServ,
      nombre: nombre,
      servicio: servicioRaw,
      categoria: categoria,
      tipoFront: tipoFront,
      precio: precio,
      disponible: activo,
      descripcion: descripcion,
      tipoReferencia: json['tipoReferencia']?.toString(),
      logoUrl: logoUrl,
    );
  }

  static String? _resolverLogoUrlSeguro(
    dynamic rawLogoUrl,
    int? parsedIdServExplicito,
    int? idServVerificado,
    int idProducto,
  ) {
    final limpio = rawLogoUrl?.toString().trim();
    if (limpio != null && limpio.isNotEmpty) {
      final sufijoProd = '/$idProducto.png';
      if (idProducto > 0 &&
          limpio.startsWith(logoBaseUrl) &&
          limpio.endsWith(sufijoProd) &&
          !_idsServicioLogoVerificados.contains(idProducto)) {
        return idServVerificado != null ? construirLogoUrl(idServVerificado) : null;
      }
      return limpio;
    }

    if (parsedIdServExplicito != null && parsedIdServExplicito > 0) {
      if (parsedIdServExplicito == idProducto &&
          !_idsServicioLogoVerificados.contains(parsedIdServExplicito)) {
        return idServVerificado != null ? construirLogoUrl(idServVerificado) : null;
      }
      return construirLogoUrl(parsedIdServExplicito);
    }

    if (idServVerificado != null) {
      return construirLogoUrl(idServVerificado);
    }

    return null;
  }

  static String _inferirMarcaServicio(String nombre, int idProducto) {
    final upper = nombre.toUpperCase();
    if (_productosAtt.contains(idProducto) || upper.contains('AT&T') || upper.contains('AT-T')) {
      return 'AT&T';
    }
    if (_productosTelcel.contains(idProducto) || upper.contains('TELCEL') || upper.contains('AMIGO')) {
      return 'Telcel';
    }
    if (_productosUnefon.contains(idProducto) || upper.contains('UNEFON')) return 'Unefon';
    if (_productosMovistar.contains(idProducto) || upper.contains('MOVISTAR')) return 'Movistar';
    if (_productosAppStore.contains(idProducto) || upper.contains('APP STORE') || upper.contains('ITUNES')) {
      return 'App Store';
    }
    if (_productosAmazon.contains(idProducto) || upper.contains('AMAZON')) return 'Amazon';
    if (_productosNetflix.contains(idProducto) || upper.contains('NETFLIX')) return 'Netflix';
    if (_productosCfe.contains(idProducto) || upper.contains('CFE') || upper.contains('LUZ')) {
      return 'CFE';
    }
    if (_productosTelmex.contains(idProducto) || upper.contains('TELMEX') || upper.contains('INFINITUM')) {
      return 'Telmex';
    }
    if (_productosIzzi.contains(idProducto) || upper.contains('IZZI')) return 'izzi';
    if (idProducto == 185 || upper.contains('AGUAKAN') || upper.contains('AGUA CANCUN')) {
      return 'Aguakan';
    }
    if (idProducto == 656 || upper.contains('AGUAS DE SALTILLO')) return 'Aguas de Saltillo';
    if (idProducto == 209 || upper.contains('AVON')) return 'Avon';
    if (idProducto == 5265 || upper.contains('ZETA GAS')) return 'Zeta Gas';
    if (upper.contains('BAIT')) return 'Bait';
    if (upper.contains('VIRGIN')) return 'Virgin Mobile';
    if (_productosPillofon.contains(idProducto) || upper.contains('PILLOFON')) return 'Pillofon';
    if (upper.contains('WIMO')) return 'Wimo';
    if (upper.contains('ULTRACEL')) return 'Ultracel';
    if (upper.contains('VALOR ')) return 'Valor Telecom';
    if (upper.contains('MIMOVIL')) return 'Mimovil';
    if (upper.contains('BIG ') || upper.contains('SUPER BIG')) return 'Bigcel';
    if (upper.contains('PLAN LIKE')) return 'Likephone';
    if (upper.contains('BIENESTAR')) return 'Internet Bienestar';
    if (upper.contains('TELMOVIL')) return 'Telmovil';
    if (upper.contains('CHIPMACROPAY')) return 'Macropay';
    if (_productosCinepolis.contains(idProducto) || upper.contains('CINEPOLIS')) return 'Cinépolis';
    if (_productosCinemex.contains(idProducto) || upper.contains('CINEMEX') || upper.contains('SALA PLATINO')) {
      return 'Cinemex';
    }
    if (upper.contains('CINEDOT')) return 'CineDot';
    if (_productosXbox.contains(idProducto) ||
        upper.contains('XBOX') ||
        upper.contains('GAME PASS') ||
        upper.contains('MINECOINS')) {
      return 'Xbox';
    }
    if (upper.contains('PLAYSTATION')) return 'PlayStation';
    if (upper.contains('NINTENDO')) return 'Nintendo';
    if (upper.contains('SPOTIFY')) return 'Spotify';
    if (upper.contains('GOOGLE')) return 'Google Play';
    if (upper.contains('YOUTUBE')) return 'YouTube';
    if (upper.contains('VIX')) return 'ViX';
    if (upper.contains('BLIZZARD')) return 'Blizzard';
    if (upper.contains('FORTNITE')) return 'Fortnite';
    if (upper.contains('FREE FIRE')) return 'Free Fire';
    if (upper.contains('ROBLOX')) return 'Roblox';
    if (upper.contains('RAZER')) return 'Razer Gold';
    if (upper.contains('TINDER')) return 'Tinder';
    if (upper.contains('STARBUCKS')) return 'Starbucks';
    if (_productosKrispy.contains(idProducto) || upper.contains('KRISPY') || upper.contains('GLASEADA')) {
      return 'Krispy Kreme';
    }
    if (upper.contains('GANDHI')) return 'Librerías Gandhi';
    if (upper.contains('ENVIAFLORES')) return 'EnvíaFlores';
    if (upper.contains('UBER')) return 'Uber';
    if (upper.contains('COPPEL')) return 'Coppel';
    if (upper.contains('ELEKTRA')) return 'Elektra';
    if (upper.contains('TOTALPLAY')) return 'Totalplay';
    if (upper.contains('MEGACABLE')) return 'Megacable';
    if (upper.contains('SKY') || upper.contains('VETV')) return 'Sky';
    if (upper.contains('DISH') || idProducto == 625) return 'Dish';
    if (upper.contains('STARTV')) return 'StarTV';
    if (upper.contains('TELEVIA')) return 'Televía';
    if (upper.contains('EASYTRIP')) return 'Easytrip';
    if (upper.contains('NATURGY') || idProducto == 7276) return 'Naturgy';
    if (upper.contains('MAXIGAS') || upper.contains('ENGIE')) return 'Engie MaxiGas';
    if (upper.contains('INFONAVIT') || idProducto == 12541) return 'Infonavit';
    if (upper.contains('AFORE') || upper.contains('APORTACION')) return 'AFORE';
    if (upper.contains('KASPERSKY')) return 'Kaspersky';
    if (upper.contains('BITDEFENDER')) return 'Bitdefender';
    if (upper.contains('NORTON')) return 'Norton';
    if (upper.contains('MCAFEE')) return 'McAfee';
    if (upper.contains('365 ')) return 'Microsoft 365';
    if (upper.contains('FACTURAFIEL')) return 'FacturaFiel';
    if (upper.contains('ABIB')) return 'ABIB';
    if (upper.contains('AGUA') ||
        upper.contains('CAPA') ||
        upper.contains('CESP') ||
        upper.contains('SIAPA') ||
        upper.contains('JMAS') ||
        upper.contains('JAPAY') ||
        upper.contains('CMAS')) {
      return 'Agua y Drenaje';
    }
    if (upper.contains('GOBIERNO') ||
        upper.contains('TESORERIA') ||
        upper.contains('SECRETARIA') ||
        upper.contains('MUNICIPIO') ||
        upper.contains('PREDIAL')) {
      return 'Gobierno y Tesorería';
    }
    if (upper.contains('STEAM') || upper.contains('TARJETA REGALO')) {
      return 'Pines Digitales';
    }
    return 'GestoPago';
  }

  static int? _inferirIdServicioVerificado(String nombre, String servicio, int idProducto) {
    if (idProducto == 185) return 56;
    if (idProducto == 656) return 187;
    if (idProducto == 209) return 79;
    if (idProducto == 5265) return 128;
    if (_productosAtt.contains(idProducto)) return 108;
    if (_productosTelcel.contains(idProducto)) return 133;
    if (_productosUnefon.contains(idProducto)) return 116;
    if (_productosAmazon.contains(idProducto)) return 71;
    if (_productosNetflix.contains(idProducto)) return 178;
    if (_productosCfe.contains(idProducto)) return 166;
    if (_productosTelmex.contains(idProducto)) return 107;
    if (_productosIzzi.contains(idProducto)) return 76;

    final upper = '$nombre $servicio'.toUpperCase();
    if (upper.contains('TELCEL') || upper.contains('AMIGO')) return 133;
    if (upper.contains('AT&T') || upper.contains('AT-T')) return 108;
    if (upper.contains('UNEFON')) return 116;
    if (upper.contains('CFE')) return 166;
    if (upper.contains('TELMEX')) return 107;
    if (upper.contains('IZZI')) return 76;
    if (upper.contains('AMAZON')) return 71;
    if (upper.contains('NETFLIX')) return 178;
    if (upper.contains('AGUAKAN')) return 56;
    if (upper.contains('AGUAS DE SALTILLO')) return 187;
    if (upper.contains('AVON')) return 79;
    if (upper.contains('ZETA GAS')) return 128;
    return null;
  }

  static int _inferirIdServicioOperacion(String nombre, String servicio, int idProducto) {
    final verificado = _inferirIdServicioVerificado(nombre, servicio, idProducto);
    if (verificado != null) {
      return verificado;
    }
    final upper = '$nombre $servicio'.toUpperCase();
    if (upper.contains('MOVISTAR') || _productosMovistar.contains(idProducto)) return 134;
    return idProducto > 0 ? idProducto : 133;
  }

  static String _clasificarCategoria(String nombre, String servicio, String? tipoFront) {
    final upper = '$nombre $servicio'.toUpperCase();
    if (upper.contains('NETFLIX') ||
        upper.contains('SPOTIFY') ||
        upper.contains('XBOX') ||
        upper.contains('GAME PASS') ||
        upper.contains('MINECOINS') ||
        upper.contains('PLAYSTATION') ||
        upper.contains('STEAM') ||
        upper.contains('PIN') ||
        upper.contains('CINEPOLIS') ||
        upper.contains('CINÉPOLIS') ||
        upper.contains('CINEMEX') ||
        upper.contains('CINEDOT') ||
        upper.contains('AMAZON') ||
        upper.contains('GOOGLE') ||
        upper.contains('APP STORE') ||
        upper.contains('NINTENDO') ||
        upper.contains('YOUTUBE') ||
        upper.contains('VIX') ||
        upper.contains('STARBUCKS') ||
        upper.contains('KRISPY') ||
        upper.contains('ROBLOX') ||
        upper.contains('FREE FIRE') ||
        upper.contains('FORTNITE') ||
        upper.contains('BLIZZARD') ||
        upper.contains('TARJETA REGALO')) {
      return 'Entretenimiento y Pines';
    }
    if (tipoFront == '1' ||
        upper.contains('RECARGA') ||
        upper.contains('TIEMPO AIRE') ||
        upper.contains('PAQUETE') ||
        upper.contains('AMIGO') ||
        upper.contains('TELCEL') ||
        upper.contains('MOVISTAR') ||
        upper.contains('AT&T') ||
        upper.contains('UNEFON') ||
        upper.contains('BAIT') ||
        upper.contains('VIRGIN') ||
        upper.contains('PILLOFON') ||
        upper.contains('WIMO') ||
        upper.contains('ULTRACEL') ||
        upper.contains('MIMOVIL') ||
        upper.contains('BIGCEL')) {
      return 'Recargas Telefónicas';
    }
    return 'Pago de Servicios';
  }

  static String _construirDescripcion(
    String nombre,
    String servicio,
    String categoria,
    double precio,
  ) {
    final montoStr =
        precio > 0 ? ' por \$${precio.toStringAsFixed(2)} MXN' : ' con monto abierto o de recibo';
    if (categoria == 'Recargas Telefónicas') {
      return 'Acreditación inmediata de tiempo aire / datos móviles para $servicio ($nombre)$montoStr a número celular de 10 dígitos.';
    }
    if (categoria == 'Entretenimiento y Pines') {
      return 'Adquisición de código o PIN electrónico para $nombre ($servicio)$montoStr con entrega inmediata en tu comprobante.';
    }
    return 'Pago electrónico de recibo o referencia para el servicio $servicio ($nombre)$montoStr procesado en línea vía GestoPago.';
  }
}
