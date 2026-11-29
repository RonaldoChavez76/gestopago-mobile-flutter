import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/input_formatters.dart';

class AuthTextField extends StatelessWidget {
  const AuthTextField({
    required this.label,
    required this.icon,
    this.controller,
    this.hintText,
    this.keyboardType,
    this.obscureText = false,
    this.readOnly = false,
    this.onToggleVisibility,
    this.validator,
    this.onChanged,
    this.autovalidateMode,
    this.maxLength,
    this.inputFormatters,
    this.textAlign = TextAlign.start,
    super.key,
  });

  final String label;
  final String? hintText;
  final IconData icon;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool readOnly;
  final VoidCallback? onToggleVisibility;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final AutovalidateMode? autovalidateMode;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final formattersSeguros = <TextInputFormatter>[
      ValidacionFormatters.antiScript,
      ...?inputFormatters,
    ];
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      readOnly: readOnly,
      validator: validator,
      onChanged: onChanged,
      autovalidateMode: autovalidateMode,
      maxLength: maxLength,
      inputFormatters: formattersSeguros,
      textAlign: textAlign,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        counterText: '',
        errorMaxLines: 2,
        filled: readOnly,
        fillColor: readOnly ? const Color(0xFFF1F5F9) : null,
        prefixIcon: Icon(icon),
        suffixIcon: onToggleVisibility != null
            ? IconButton(
                tooltip: obscureText
                    ? 'Mostrar contraseña'
                    : 'Ocultar contraseña',
                onPressed: onToggleVisibility,
                icon: Icon(
                  obscureText
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              )
            : readOnly
                ? const Icon(Icons.lock_outline_rounded, size: 18)
                : null,
      ),
    );
  }
}
