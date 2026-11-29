import 'package:flutter/services.dart';

class AntiScriptInputFormatter extends TextInputFormatter {
  static final List<RegExp> _patronesMaliciosos = [
    RegExp(
      r'<\s*/?\s*(script|iframe|object|embed|svg|img|style|link|meta|form|input|body|html|head|base|applet)\b',
      caseSensitive: false,
    ),
    RegExp(r'<\s*/?\s*[a-zA-Z][^>]*>'),
    RegExp(r'(javascript|vbscript)\s*:', caseSensitive: false),
    RegExp(r'data\s*:\s*text/html', caseSensitive: false),
    RegExp(r'\bon[a-z]{2,20}\s*=', caseSensitive: false),
    RegExp(
      r'\b(eval|settimeout|setinterval|alert|prompt|confirm)\s*\(',
      caseSensitive: false,
    ),
    RegExp(
      r'\bdocument\s*\.\s*(cookie|write|domain|location)\b',
      caseSensitive: false,
    ),
    RegExp(r'\bwindow\s*\.\s*location\b', caseSensitive: false),
    RegExp(r'\$\{[^}]*\}'),
    RegExp(r'(--|/\*|\*/)'),
    RegExp(r'\bunion\s+(all\s+)?select\b', caseSensitive: false),
    RegExp(
      r'\b(drop|alter|truncate|delete)\s+(table|database|from)\b',
      caseSensitive: false,
    ),
    RegExp(r"'\s*(or|and)\s*['\d]+\s*=\s*['\d]+", caseSensitive: false),
  ];

  static bool contieneScriptMalicioso(String texto) {
    if (texto.isEmpty) {
      return false;
    }
    for (final patron in _patronesMaliciosos) {
      if (patron.hasMatch(texto)) {
        return true;
      }
    }
    return false;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (contieneScriptMalicioso(newValue.text)) {
      return oldValue;
    }
    return newValue;
  }
}

class ValidacionFormatters {
  ValidacionFormatters._();

  static final TextInputFormatter antiScript = AntiScriptInputFormatter();

  static final TextInputFormatter soloLetras =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñÜü ]'));
  static final TextInputFormatter fechaIso =
      FilteringTextInputFormatter.allow(RegExp(r'[0-9\-]'));
  static final TextInputFormatter sinEspacios =
      FilteringTextInputFormatter.deny(RegExp(r'\s'));
  static final TextInputFormatter soloDigitos = FilteringTextInputFormatter.digitsOnly;
  static final TextInputFormatter decimal =
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'));
  static final TextInputFormatter curp =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]'));
  static final TextInputFormatter rfc =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9&Ññ]'));
  static final TextInputFormatter ocupacion =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñÜü.\-/ ]'));
  static final TextInputFormatter empresa =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñÜü0-9.,&\-/ ]'));
  static final TextInputFormatter calle =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñÜü0-9.,#\-/ ]'));
  static final TextInputFormatter colonia =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñÜü0-9.\- ]'));
  static final TextInputFormatter lugar =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñÜü.\- ]'));
  static final TextInputFormatter numeroDomicilio =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-/]'));
}
