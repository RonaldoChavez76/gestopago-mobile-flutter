import 'package:flutter/material.dart';

import '../models/product_models.dart';

class ProductLogoAvatar extends StatefulWidget {
  const ProductLogoAvatar({
    required this.producto,
    this.size = 44,
    super.key,
  });

  final CatalogProduct producto;
  final double size;

  static final Set<String> urlsFallidas = <String>{};

  static void limpiarCacheLogosFallidos() {
    urlsFallidas.clear();
  }

  @override
  State<ProductLogoAvatar> createState() => _ProductLogoAvatarState();
}

class _ProductLogoAvatarState extends State<ProductLogoAvatar> {
  bool _falloRed = false;

  @override
  void didUpdateWidget(covariant ProductLogoAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.producto.logoUrl != widget.producto.logoUrl) {
      final nueva = widget.producto.logoUrl;
      _falloRed = nueva != null && ProductLogoAvatar.urlsFallidas.contains(nueva);
    }
  }

  @override
  Widget build(BuildContext context) {
    final identidad = _IdentidadMarcaMovil.paraProducto(
      widget.producto,
      Theme.of(context).colorScheme,
    );
    final url = widget.producto.logoUrl;
    final usarImagen = url != null &&
        url.isNotEmpty &&
        !_falloRed &&
        !ProductLogoAvatar.urlsFallidas.contains(url);

    final insigniaMarca = Container(
      width: widget.size,
      height: widget.size,
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      decoration: BoxDecoration(
        color: identidad.colorFondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: identidad.colorBorde),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              identidad.icono,
              color: identidad.colorTexto,
              size: widget.size * 0.34,
            ),
            const SizedBox(height: 1),
            Text(
              identidad.sigla,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: identidad.colorTexto,
                fontWeight: FontWeight.w900,
                fontSize: widget.size * 0.22,
                height: 1.05,
                letterSpacing: 0.2,
              ),
            ),
            if (identidad.subtitulo != null)
              Text(
                identidad.subtitulo!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: identidad.colorTexto.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w700,
                  fontSize: widget.size * 0.16,
                  height: 1.0,
                ),
              ),
          ],
        ),
      ),
    );

    if (!usarImagen) {
      return insigniaMarca;
    }

    return Container(
      width: widget.size,
      height: widget.size,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD9E2E7)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          url,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) {
            ProductLogoAvatar.urlsFallidas.add(url);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_falloRed) {
                setState(() => _falloRed = true);
              }
            });
            return insigniaMarca;
          },
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return insigniaMarca;
          },
        ),
      ),
    );
  }
}

class _IdentidadMarcaMovil {
  const _IdentidadMarcaMovil({
    required this.sigla,
    required this.icono,
    required this.colorFondo,
    required this.colorTexto,
    required this.colorBorde,
    this.subtitulo,
  });

  final String sigla;
  final String? subtitulo;
  final IconData icono;
  final Color colorFondo;
  final Color colorTexto;
  final Color colorBorde;

  static String _extraerMonograma(String servicio, String nombre) {
    final fuente = (servicio.isNotEmpty &&
            servicio != 'GestoPago' &&
            servicio != 'GestoPago Servicios')
        ? servicio
        : nombre;
    final limpia = fuente.replaceAll(RegExp(r'[^A-Za-zÁÉÍÓÚáéíóúÑñ0-9 ]'), ' ').trim();
    if (limpia.isEmpty) return 'GP';
    final partes = limpia.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.length == 1) {
      final p = partes.first.toUpperCase();
      return p.length <= 4 ? p : p.substring(0, 4);
    }
    return partes.take(3).map((p) => p[0]).join().toUpperCase();
  }

  static _IdentidadMarcaMovil paraProducto(CatalogProduct producto, ColorScheme scheme) {
    final upper = '${producto.servicio} ${producto.nombre}'.toUpperCase();

    if (upper.contains('TELCEL') || upper.contains('AMIGO')) {
      return const _IdentidadMarcaMovil(
        sigla: 'TELCEL',
        icono: Icons.phone_android_rounded,
        colorFondo: Color(0xFF00338D),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF002669),
      );
    }
    if (upper.contains('AT&T') || upper.contains('AT-T')) {
      return const _IdentidadMarcaMovil(
        sigla: 'AT&T',
        icono: Icons.phone_android_rounded,
        colorFondo: Color(0xFF009FDB),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF007FB0),
      );
    }
    if (upper.contains('MOVISTAR')) {
      return const _IdentidadMarcaMovil(
        sigla: 'MOVI',
        subtitulo: '5G',
        icono: Icons.phone_android_rounded,
        colorFondo: Color(0xFF019DF4),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF0284C7),
      );
    }
    if (upper.contains('UNEFON')) {
      return const _IdentidadMarcaMovil(
        sigla: 'UNEFON',
        icono: Icons.phone_android_rounded,
        colorFondo: Color(0xFFFFD100),
        colorTexto: Color(0xFF0F172A),
        colorBorde: Color(0xFFF59E0B),
      );
    }
    if (upper.contains('BAIT')) {
      return const _IdentidadMarcaMovil(
        sigla: 'BAIT',
        icono: Icons.phone_android_rounded,
        colorFondo: Color(0xFFFACC15),
        colorTexto: Color(0xFF09090B),
        colorBorde: Color(0xFFEAB308),
      );
    }
    if (upper.contains('VIRGIN')) {
      return const _IdentidadMarcaMovil(
        sigla: 'VIRGIN',
        icono: Icons.phone_android_rounded,
        colorFondo: Color(0xFFE11D48),
        colorTexto: Colors.white,
        colorBorde: Color(0xFFBE123C),
      );
    }
    if (upper.contains('PILLOFON')) {
      return const _IdentidadMarcaMovil(
        sigla: 'PILLO',
        icono: Icons.phone_android_rounded,
        colorFondo: Color(0xFF6D28D9),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF5B21B6),
      );
    }
    if (upper.contains('APP STORE') || upper.contains('ITUNES')) {
      return const _IdentidadMarcaMovil(
        sigla: 'APP',
        subtitulo: 'STORE',
        icono: Icons.card_giftcard_rounded,
        colorFondo: Color(0xFF0284C7),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF0369A1),
      );
    }
    if (upper.contains('AMAZON')) {
      return const _IdentidadMarcaMovil(
        sigla: 'AMZN',
        icono: Icons.card_giftcard_rounded,
        colorFondo: Color(0xFF232F3E),
        colorTexto: Color(0xFFFF9900),
        colorBorde: Color(0xFF1E293B),
      );
    }
    if (upper.contains('NETFLIX')) {
      return const _IdentidadMarcaMovil(
        sigla: 'NFLX',
        icono: Icons.live_tv_rounded,
        colorFondo: Color(0xFF141414),
        colorTexto: Color(0xFFE50914),
        colorBorde: Color(0xFF262626),
      );
    }
    if (upper.contains('SPOTIFY')) {
      return const _IdentidadMarcaMovil(
        sigla: 'SPOT',
        icono: Icons.card_giftcard_rounded,
        colorFondo: Color(0xFF1DB954),
        colorTexto: Color(0xFF052E16),
        colorBorde: Color(0xFF16A34A),
      );
    }
    if (upper.contains('XBOX') || upper.contains('GAME PASS') || upper.contains('MINECOINS')) {
      return const _IdentidadMarcaMovil(
        sigla: 'XBOX',
        icono: Icons.sports_esports_rounded,
        colorFondo: Color(0xFF107C10),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF166534),
      );
    }
    if (upper.contains('PLAYSTATION')) {
      return const _IdentidadMarcaMovil(
        sigla: 'PSN',
        icono: Icons.sports_esports_rounded,
        colorFondo: Color(0xFF00439C),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF1E3A8A),
      );
    }
    if (upper.contains('NINTENDO')) {
      return const _IdentidadMarcaMovil(
        sigla: 'NINT',
        icono: Icons.sports_esports_rounded,
        colorFondo: Color(0xFFE60012),
        colorTexto: Colors.white,
        colorBorde: Color(0xFFB91C1C),
      );
    }
    if (upper.contains('GOOGLE')) {
      return const _IdentidadMarcaMovil(
        sigla: 'PLAY',
        icono: Icons.card_giftcard_rounded,
        colorFondo: Color(0xFF0F9D58),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF047857),
      );
    }
    if (upper.contains('YOUTUBE')) {
      return const _IdentidadMarcaMovil(
        sigla: 'YT',
        subtitulo: 'PRO',
        icono: Icons.live_tv_rounded,
        colorFondo: Color(0xFFFF0000),
        colorTexto: Colors.white,
        colorBorde: Color(0xFFB91C1C),
      );
    }
    if (upper.contains('VIX')) {
      return const _IdentidadMarcaMovil(
        sigla: 'ViX',
        icono: Icons.live_tv_rounded,
        colorFondo: Color(0xFFFF5900),
        colorTexto: Colors.white,
        colorBorde: Color(0xFFEA580C),
      );
    }
    if (upper.contains('CINEPOLIS') || upper.contains('CINÉPOLIS')) {
      return const _IdentidadMarcaMovil(
        sigla: 'CINE',
        subtitulo: 'VIP',
        icono: Icons.movie_outlined,
        colorFondo: Color(0xFF0B2265),
        colorTexto: Color(0xFFFACC15),
        colorBorde: Color(0xFF172554),
      );
    }
    if (upper.contains('CINEMEX') || upper.contains('CINEDOT')) {
      return _IdentidadMarcaMovil(
        sigla: upper.contains('CINEDOT') ? 'CDOT' : 'CMX',
        icono: Icons.movie_outlined,
        colorFondo: const Color(0xFFCE1126),
        colorTexto: Colors.white,
        colorBorde: const Color(0xFF991B1B),
      );
    }
    if (upper.contains('CFE') || upper.contains('LUZ')) {
      return const _IdentidadMarcaMovil(
        sigla: 'CFE',
        icono: Icons.bolt_rounded,
        colorFondo: Color(0xFF008E5A),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF047857),
      );
    }
    if (upper.contains('TELMEX')) {
      return const _IdentidadMarcaMovil(
        sigla: 'TLMX',
        icono: Icons.router_rounded,
        colorFondo: Color(0xFF0066B3),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF075985),
      );
    }
    if (upper.contains('TOTALPLAY')) {
      return const _IdentidadMarcaMovil(
        sigla: 'TPLAY',
        icono: Icons.router_rounded,
        colorFondo: Color(0xFF0F172A),
        colorTexto: Color(0xFFF0ABFC),
        colorBorde: Color(0xFF1E293B),
      );
    }
    if (upper.contains('IZZI')) {
      return const _IdentidadMarcaMovil(
        sigla: 'IZZI',
        icono: Icons.router_rounded,
        colorFondo: Color(0xFFFF0066),
        colorTexto: Colors.white,
        colorBorde: Color(0xFFBE185D),
      );
    }
    if (upper.contains('MEGACABLE')) {
      return const _IdentidadMarcaMovil(
        sigla: 'MEGA',
        icono: Icons.router_rounded,
        colorFondo: Color(0xFF0055A5),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF1E40AF),
      );
    }
    if (upper.contains('SKY') || upper.contains('VETV') || upper.contains('DISH')) {
      return _IdentidadMarcaMovil(
        sigla: upper.contains('DISH') ? 'DISH' : 'SKY',
        icono: Icons.live_tv_rounded,
        colorFondo: upper.contains('DISH') ? const Color(0xFFD91E18) : const Color(0xFF0033A0),
        colorTexto: Colors.white,
        colorBorde: const Color(0xFF334155),
      );
    }
    if (upper.contains('STARBUCKS')) {
      return const _IdentidadMarcaMovil(
        sigla: 'SBX',
        icono: Icons.card_giftcard_rounded,
        colorFondo: Color(0xFF00704A),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF065F46),
      );
    }
    if (upper.contains('KRISPY')) {
      return const _IdentidadMarcaMovil(
        sigla: 'KK',
        icono: Icons.card_giftcard_rounded,
        colorFondo: Color(0xFF006937),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF065F46),
      );
    }
    if (upper.contains('TELEVIA') || upper.contains('TELEVÍA') || upper.contains('EASYTRIP')) {
      return const _IdentidadMarcaMovil(
        sigla: 'TAG',
        icono: Icons.receipt_long_rounded,
        colorFondo: Color(0xFF0284C7),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF0369A1),
      );
    }
    if (upper.contains('AGUA')) {
      return const _IdentidadMarcaMovil(
        sigla: 'AGUA',
        icono: Icons.water_drop_outlined,
        colorFondo: Color(0xFF0E7490),
        colorTexto: Colors.white,
        colorBorde: Color(0xFF155E75),
      );
    }
    if (upper.contains('GOBIERNO') || upper.contains('TESORERIA')) {
      return const _IdentidadMarcaMovil(
        sigla: 'GOB',
        icono: Icons.account_balance_outlined,
        colorFondo: Color(0xFF1E293B),
        colorTexto: Color(0xFFFDE68A),
        colorBorde: Color(0xFF334155),
      );
    }

    final sigla = _extraerMonograma(producto.servicio, producto.nombre);
    if (producto.categoria == 'Recargas Telefónicas') {
      return _IdentidadMarcaMovil(
        sigla: sigla,
        icono: Icons.phone_android_rounded,
        colorFondo: scheme.primaryContainer,
        colorTexto: scheme.onPrimaryContainer,
        colorBorde: scheme.primary.withValues(alpha: 0.25),
      );
    }
    if (producto.categoria == 'Entretenimiento y Pines') {
      return _IdentidadMarcaMovil(
        sigla: sigla,
        icono: Icons.card_giftcard_rounded,
        colorFondo: scheme.tertiaryContainer,
        colorTexto: scheme.onTertiaryContainer,
        colorBorde: scheme.tertiary.withValues(alpha: 0.25),
      );
    }
    return _IdentidadMarcaMovil(
      sigla: sigla,
      icono: Icons.receipt_long_rounded,
      colorFondo: scheme.secondaryContainer,
      colorTexto: scheme.onSecondaryContainer,
      colorBorde: scheme.secondary.withValues(alpha: 0.25),
    );
  }
}
