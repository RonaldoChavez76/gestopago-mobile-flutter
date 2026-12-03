import '../core/network/api_client.dart';

class EstadoMunicipiosCatalogo {
  const EstadoMunicipiosCatalogo({
    required this.estado,
    required this.municipios,
  });

  final String estado;
  final List<String> municipios;
}

class NacionalidadCatalogo {
  const NacionalidadCatalogo({
    required this.nacionalidad,
    required this.pais,
  });

  final String nacionalidad;
  final String pais;
}

class IngresoMensualCatalogo {
  const IngresoMensualCatalogo({
    required this.etiqueta,
    required this.valor,
  });

  final String etiqueta;
  final String valor;
}

class CodigoPostalInfo {
  const CodigoPostalInfo({
    required this.codigoPostal,
    required this.encontrado,
    required this.pais,
    required this.estado,
    required this.municipioSugerido,
    required this.municipiosEstado,
    required this.colonias,
  });

  final String codigoPostal;
  final bool encontrado;
  final String pais;
  final String estado;
  final String municipioSugerido;
  final List<String> municipiosEstado;
  final List<String> colonias;
}

const List<EstadoMunicipiosCatalogo> estadosMexicoFallback = [
  EstadoMunicipiosCatalogo(estado: 'Aguascalientes', municipios: ['Aguascalientes', 'Jesús María', 'Calvillo', 'Rincón de Romos', 'Pabellón de Arteaga']),
  EstadoMunicipiosCatalogo(estado: 'Baja California', municipios: ['Tijuana', 'Mexicali', 'Ensenada', 'Playas de Rosarito', 'Tecate']),
  EstadoMunicipiosCatalogo(estado: 'Baja California Sur', municipios: ['La Paz', 'Los Cabos', 'Comondú', 'Mulegé', 'Loreto']),
  EstadoMunicipiosCatalogo(estado: 'Campeche', municipios: ['Campeche', 'Carmen', 'Champotón', 'Escárcega', 'Calkiní']),
  EstadoMunicipiosCatalogo(estado: 'Chiapas', municipios: ['Tuxtla Gutiérrez', 'Tapachula', 'San Cristóbal de las Casas', 'Comitán de Domínguez', 'Palenque']),
  EstadoMunicipiosCatalogo(estado: 'Chihuahua', municipios: ['Chihuahua', 'Juárez', 'Cuauhtémoc', 'Delicias', 'Hidalgo del Parral']),
  EstadoMunicipiosCatalogo(estado: 'Ciudad de México', municipios: ['Álvaro Obregón', 'Azcapotzalco', 'Benito Juárez', 'Coyoacán', 'Cuajimalpa de Morelos', 'Cuauhtémoc', 'Gustavo A. Madero', 'Iztacalco', 'Iztapalapa', 'Magdalena Contreras', 'Miguel Hidalgo', 'Milpa Alta', 'Tláhuac', 'Tlalpan', 'Venustiano Carranza', 'Xochimilco']),
  EstadoMunicipiosCatalogo(estado: 'Coahuila', municipios: ['Saltillo', 'Torreón', 'Monclova', 'Piedras Negras', 'Acuña', 'Ramos Arizpe']),
  EstadoMunicipiosCatalogo(estado: 'Colima', municipios: ['Colima', 'Manzanillo', 'Tecomán', 'Villa de Álvarez', 'Armería']),
  EstadoMunicipiosCatalogo(estado: 'Durango', municipios: ['Durango', 'Gómez Palacio', 'Lerdo', 'Pueblo Nuevo', 'Santiago Papasquiaro']),
  EstadoMunicipiosCatalogo(estado: 'Estado de México', municipios: ['Toluca', 'Ecatepec de Morelos', 'Naucalpan de Juárez', 'Nezahualcóyotl', 'Tlalnepantla de Baz', 'Atizapán de Zaragoza', 'Metepec', 'Cuautitlán Izcalli', 'Texcoco']),
  EstadoMunicipiosCatalogo(estado: 'Guanajuato', municipios: ['San Felipe', 'León', 'Guanajuato', 'Irapuato', 'Celaya', 'Salamanca', 'Dolores Hidalgo', 'San Miguel de Allende', 'Silao', 'Pénjamo', 'Valle de Santiago', 'Acámbaro']),
  EstadoMunicipiosCatalogo(estado: 'Guerrero', municipios: ['Acapulco de Juárez', 'Chilpancingo de los Bravo', 'Iguala de la Independencia', 'Zihuatanejo de Azueta', 'Taxco de Alarcón']),
  EstadoMunicipiosCatalogo(estado: 'Hidalgo', municipios: ['Pachuca de Soto', 'Tulancingo de Bravo', 'Tula de Allende', 'Mineral de la Reforma', 'Huejutla de Reyes']),
  EstadoMunicipiosCatalogo(estado: 'Jalisco', municipios: ['Guadalajara', 'Zapopan', 'San Pedro Tlaquepaque', 'Tlajomulco de Zúñiga', 'Tonalá', 'Puerto Vallarta', 'Lagos de Moreno']),
  EstadoMunicipiosCatalogo(estado: 'Michoacán', municipios: ['Morelia', 'Uruapan', 'Zamora', 'Lázaro Cárdenas', 'Zitácuaro', 'Pátzcuaro']),
  EstadoMunicipiosCatalogo(estado: 'Morelos', municipios: ['Cuernavaca', 'Jiutepec', 'Cuautla', 'Temixco', 'Yautepec']),
  EstadoMunicipiosCatalogo(estado: 'Nayarit', municipios: ['Tepic', 'Bahía de Banderas', 'Santiago Ixcuintla', 'Compostela', 'Xalisco']),
  EstadoMunicipiosCatalogo(estado: 'Nuevo León', municipios: ['Monterrey', 'Guadalupe', 'Apodaca', 'San Nicolás de los Garza', 'San Pedro Garza García', 'Santa Catarina', 'General Escobedo']),
  EstadoMunicipiosCatalogo(estado: 'Oaxaca', municipios: ['Oaxaca de Juárez', 'San Juan Bautista Tuxtepec', 'Salina Cruz', 'Juchitán de Zaragoza', 'Santa Cruz Xoxocotlán']),
  EstadoMunicipiosCatalogo(estado: 'Puebla', municipios: ['Puebla', 'Tehuacán', 'San Andrés Cholula', 'San Pedro Cholula', 'Atlixco', 'San Martín Texmelucan']),
  EstadoMunicipiosCatalogo(estado: 'Querétaro', municipios: ['Querétaro', 'San Juan del Río', 'Corregidora', 'El Marqués', 'Tequisquiapan']),
  EstadoMunicipiosCatalogo(estado: 'Quintana Roo', municipios: ['Benito Juárez', 'Solidaridad', 'Othón P. Blanco', 'Cozumel', 'Tulum', 'Cancún']),
  EstadoMunicipiosCatalogo(estado: 'San Luis Potosí', municipios: ['San Luis Potosí', 'Soledad de Graciano Sánchez', 'Ciudad Valles', 'Matehuala', 'Rioverde']),
  EstadoMunicipiosCatalogo(estado: 'Sinaloa', municipios: ['Culiacán', 'Mazatlán', 'Ahome', 'Guasave', 'Navolato']),
  EstadoMunicipiosCatalogo(estado: 'Sonora', municipios: ['Hermosillo', 'Cajeme', 'Nogales', 'San Luis Río Colorado', 'Guaymas']),
  EstadoMunicipiosCatalogo(estado: 'Tabasco', municipios: ['Centro', 'Cárdenas', 'Comalcalco', 'Huimanguillo', 'Macuspana']),
  EstadoMunicipiosCatalogo(estado: 'Tamaulipas', municipios: ['Reynosa', 'Matamoros', 'Nuevo Laredo', 'Tampico', 'Victoria', 'Ciudad Madero']),
  EstadoMunicipiosCatalogo(estado: 'Tlaxcala', municipios: ['Tlaxcala', 'Apizaco', 'Huamantla', 'Chiautempan', 'Zacatelco']),
  EstadoMunicipiosCatalogo(estado: 'Veracruz', municipios: ['Veracruz', 'Xalapa', 'Coatzacoalcos', 'Córdoba', 'Orizaba', 'Poza Rica de Hidalgo', 'Boca del Río']),
  EstadoMunicipiosCatalogo(estado: 'Yucatán', municipios: ['Mérida', 'Kanasín', 'Valladolid', 'Progreso', 'Tizimín']),
  EstadoMunicipiosCatalogo(estado: 'Zacatecas', municipios: ['Zacatecas', 'Guadalupe', 'Fresnillo', 'Jerez', 'Río Grande']),
];

const List<NacionalidadCatalogo> nacionalidadesFallback = [
  NacionalidadCatalogo(nacionalidad: 'Mexicana', pais: 'México'),
  NacionalidadCatalogo(nacionalidad: 'Estadounidense', pais: 'Estados Unidos'),
  NacionalidadCatalogo(nacionalidad: 'Canadiense', pais: 'Canadá'),
  NacionalidadCatalogo(nacionalidad: 'Colombiana', pais: 'Colombia'),
  NacionalidadCatalogo(nacionalidad: 'Argentina', pais: 'Argentina'),
  NacionalidadCatalogo(nacionalidad: 'Española', pais: 'España'),
  NacionalidadCatalogo(nacionalidad: 'Chilena', pais: 'Chile'),
  NacionalidadCatalogo(nacionalidad: 'Peruana', pais: 'Perú'),
  NacionalidadCatalogo(nacionalidad: 'Brasileña', pais: 'Brasil'),
  NacionalidadCatalogo(nacionalidad: 'Ecuatoriana', pais: 'Ecuador'),
  NacionalidadCatalogo(nacionalidad: 'Venezolana', pais: 'Venezuela'),
  NacionalidadCatalogo(nacionalidad: 'Guatemalteca', pais: 'Guatemala'),
  NacionalidadCatalogo(nacionalidad: 'Hondureña', pais: 'Honduras'),
  NacionalidadCatalogo(nacionalidad: 'Salvadoreña', pais: 'El Salvador'),
  NacionalidadCatalogo(nacionalidad: 'Costarricense', pais: 'Costa Rica'),
  NacionalidadCatalogo(nacionalidad: 'Panameña', pais: 'Panamá'),
  NacionalidadCatalogo(nacionalidad: 'Cubana', pais: 'Cuba'),
  NacionalidadCatalogo(nacionalidad: 'Dominicana', pais: 'República Dominicana'),
  NacionalidadCatalogo(nacionalidad: 'Uruguaya', pais: 'Uruguay'),
  NacionalidadCatalogo(nacionalidad: 'Paraguaya', pais: 'Paraguay'),
  NacionalidadCatalogo(nacionalidad: 'Boliviana', pais: 'Bolivia'),
  NacionalidadCatalogo(nacionalidad: 'Alemana', pais: 'Alemania'),
  NacionalidadCatalogo(nacionalidad: 'Francesa', pais: 'Francia'),
  NacionalidadCatalogo(nacionalidad: 'Italiana', pais: 'Italia'),
  NacionalidadCatalogo(nacionalidad: 'Británica', pais: 'Reino Unido'),
  NacionalidadCatalogo(nacionalidad: 'Portuguesa', pais: 'Portugal'),
  NacionalidadCatalogo(nacionalidad: 'Japonesa', pais: 'Japón'),
  NacionalidadCatalogo(nacionalidad: 'Coreana', pais: 'Corea del Sur'),
  NacionalidadCatalogo(nacionalidad: 'China', pais: 'China'),
];

const List<String> ocupacionesFallback = [
  'Estudiante',
  'Empleado de sector privado',
  'Servidor público',
  'Comerciante',
  'Empresario / Independiente',
  'Ingeniero en sistemas / Tecnología',
  'Docente / Académico',
  'Profesional de la salud',
  'Contador / Finanzas',
  'Abogado / Jurídico',
  'Arquitecto / Diseño',
  'Técnico / Oficio',
  'Agricultor / Ganadero',
  'Transportista / Logística',
  'Ventas / Atención a clientes',
  'Administración / Recursos Humanos',
  'Mercadotecnia / Comunicación',
  'Trabajo del hogar',
  'Jubilado / Pensionado',
];

const List<IngresoMensualCatalogo> ingresosMensualesFallback = [
  IngresoMensualCatalogo(etiqueta: 'Menos de \$5,000 MXN', valor: '4000'),
  IngresoMensualCatalogo(etiqueta: '\$5,000 a \$10,000 MXN', valor: '7500'),
  IngresoMensualCatalogo(etiqueta: '\$10,001 a \$15,000 MXN', valor: '12500'),
  IngresoMensualCatalogo(etiqueta: '\$15,001 a \$25,000 MXN', valor: '20000'),
  IngresoMensualCatalogo(etiqueta: '\$25,001 a \$40,000 MXN', valor: '32500'),
  IngresoMensualCatalogo(etiqueta: '\$40,001 a \$60,000 MXN', valor: '50000'),
  IngresoMensualCatalogo(etiqueta: '\$60,001 a \$100,000 MXN', valor: '80000'),
  IngresoMensualCatalogo(etiqueta: 'Más de \$100,000 MXN', valor: '120000'),
];

class CatalogoRegistroService {
  CatalogoRegistroService({required this.apiClient});

  final ApiClient apiClient;

  Future<List<EstadoMunicipiosCatalogo>> obtenerEstados() async {
    try {
      final resp = await apiClient.getJson('/catalogos/estados', requiereAuth: false);
      final data = resp['data'];
      if (data is List && data.isNotEmpty) {
        final lista = <EstadoMunicipiosCatalogo>[];
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            final estado = (item['estado'] ?? '').toString().trim();
            final muns = item['municipios'] is List
                ? (item['municipios'] as List).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
                : <String>[];
            if (estado.isNotEmpty) {
              lista.add(EstadoMunicipiosCatalogo(estado: estado, municipios: muns));
            }
          }
        }
        if (lista.isNotEmpty) return lista;
      }
    } catch (_) {
      return estadosMexicoFallback;
    }
    return estadosMexicoFallback;
  }

  Future<List<NacionalidadCatalogo>> obtenerNacionalidades() async {
    try {
      final resp = await apiClient.getJson('/catalogos/nacionalidades', requiereAuth: false);
      final data = resp['data'];
      if (data is List && data.isNotEmpty) {
        final lista = <NacionalidadCatalogo>[];
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            final nac = (item['nacionalidad'] ?? '').toString().trim();
            final pais = (item['pais'] ?? '').toString().trim();
            if (nac.isNotEmpty) {
              lista.add(NacionalidadCatalogo(nacionalidad: nac, pais: pais));
            }
          }
        }
        if (lista.isNotEmpty) return lista;
      }
    } catch (_) {
      return nacionalidadesFallback;
    }
    return nacionalidadesFallback;
  }

  Future<List<String>> obtenerOcupaciones() async {
    try {
      final resp = await apiClient.getJson('/catalogos/ocupaciones', requiereAuth: false);
      final data = resp['data'];
      if (data is List && data.isNotEmpty) {
        final lista = data.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
        if (lista.isNotEmpty) return lista;
      }
    } catch (_) {
      return ocupacionesFallback;
    }
    return ocupacionesFallback;
  }

  Future<List<IngresoMensualCatalogo>> obtenerIngresosMensuales() async {
    try {
      final resp = await apiClient.getJson('/catalogos/ingresos-mensuales', requiereAuth: false);
      final data = resp['data'];
      if (data is List && data.isNotEmpty) {
        final lista = <IngresoMensualCatalogo>[];
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            final etiqueta = (item['etiqueta'] ?? '').toString().trim();
            final numero = num.tryParse((item['valor'] ?? '').toString().trim());
            if (etiqueta.isNotEmpty && numero != null && numero > 0) {
              final valorNorm = numero == numero.toInt()
                  ? numero.toInt().toString()
                  : numero.toString();
              lista.add(IngresoMensualCatalogo(etiqueta: etiqueta, valor: valorNorm));
            }
          }
        }
        if (lista.isNotEmpty) return lista;
      }
    } catch (_) {
      return ingresosMensualesFallback;
    }
    return ingresosMensualesFallback;
  }

  Future<CodigoPostalInfo> consultarCodigoPostal(String codigoPostal) async {
    final limpio = codigoPostal.trim();
    if (!RegExp(r'^[0-9]{5}$').hasMatch(limpio)) {
      return CodigoPostalInfo(
        codigoPostal: limpio,
        encontrado: false,
        pais: 'México',
        estado: '',
        municipioSugerido: '',
        municipiosEstado: const [],
        colonias: const [],
      );
    }

    try {
      final resp = await apiClient.getJson(
        '/catalogos/codigo-postal/$limpio',
        requiereAuth: false,
      );
      final raw = resp['data'];
      if (raw is Map<String, dynamic>) {
        return CodigoPostalInfo(
          codigoPostal: (raw['codigoPostal'] ?? limpio).toString(),
          encontrado: raw['encontrado'] == true,
          pais: (raw['pais'] ?? 'México').toString(),
          estado: (raw['estado'] ?? '').toString(),
          municipioSugerido: (raw['municipioSugerido'] ?? '').toString(),
          municipiosEstado: raw['municipiosEstado'] is List
              ? (raw['municipiosEstado'] as List).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
              : const [],
          colonias: raw['colonias'] is List
              ? (raw['colonias'] as List).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
              : const [],
        );
      }
    } catch (_) {}

    return CodigoPostalInfo(
      codigoPostal: limpio,
      encontrado: false,
      pais: 'México',
      estado: '',
      municipioSugerido: '',
      municipiosEstado: const [],
      colonias: const [],
    );
  }

  Future<({bool disponible, String mensaje})> verificarCorreoDisponible(String correo) async {
    final limpio = correo.trim();
    if (limpio.isEmpty) {
      return (disponible: true, mensaje: '');
    }
    try {
      final resp = await apiClient.getJson(
        '/catalogos/correo-disponible',
        queryParameters: {'correo': limpio},
        requiereAuth: false,
      );
      final raw = resp['data'];
      if (raw is Map<String, dynamic>) {
        final disponible = raw['disponible'] != false;
        final mensaje = (raw['mensaje'] ?? '').toString().trim();
        return (disponible: disponible, mensaje: mensaje);
      }
    } catch (_) {}
    return (disponible: true, mensaje: '');
  }
}
