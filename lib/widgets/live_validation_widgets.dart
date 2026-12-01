import 'package:flutter/material.dart';

class FieldLiveStatusText extends StatelessWidget {
  const FieldLiveStatusText({
    required this.valor,
    required this.ayudaPendiente,
    this.error,
    this.requerido = true,
    this.ayudaValido = 'Válido',
    this.mostrarErrorVacio = false,
    this.activo = false,
    super.key,
  });

  final String valor;
  final String? error;
  final bool requerido;
  final String ayudaPendiente;
  final String ayudaValido;
  final bool mostrarErrorVacio;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    final limpio = valor.trim();
    final estaVacio = limpio.isEmpty;

    if (!activo) {
      if (estaVacio) {
        if (!(requerido && mostrarErrorVacio && error != null)) {
          return const SizedBox.shrink();
        }
      } else if (error == null) {
        return const SizedBox.shrink();
      }
    }

    late final IconData icono;
    late final Color color;
    late final String texto;

    if (estaVacio) {
      if (requerido && mostrarErrorVacio && error != null) {
        icono = Icons.error_outline_rounded;
        color = Colors.red.shade700;
        texto = error!;
      } else {
        icono = Icons.schedule_rounded;
        color = requerido ? Colors.amber.shade900 : Colors.blueGrey.shade600;
        texto = requerido ? 'Falta: $ayudaPendiente' : 'Opcional: $ayudaPendiente';
      }
    } else if (error != null) {
      icono = Icons.error_outline_rounded;
      color = Colors.red.shade700;
      texto = error!;
    } else {
      icono = Icons.check_circle_outline_rounded;
      color = Colors.green.shade800;
      texto = ayudaValido;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(icono, size: 13.5, color: color),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PasswordLiveChecklistCard extends StatelessWidget {
  const PasswordLiveChecklistCard({
    required this.password,
    this.confirmarPassword,
    this.passwordActualParaComparar,
    this.visible = true,
    super.key,
  });

  final String password;
  final String? confirmarPassword;
  final String? passwordActualParaComparar;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) {
      return const SizedBox.shrink();
    }
    final reglas = <_ReglaPassword>[
      _ReglaPassword(
        etiqueta: 'Entre 8 y 12 caracteres',
        cumple: password.length >= 8 && password.length <= 12,
      ),
      _ReglaPassword(
        etiqueta: 'Al menos una mayúscula (A-Z)',
        cumple: RegExp(r'[A-Z]').hasMatch(password),
      ),
      _ReglaPassword(
        etiqueta: 'Al menos una minúscula (a-z)',
        cumple: RegExp(r'[a-z]').hasMatch(password),
      ),
      _ReglaPassword(
        etiqueta: 'Al menos un número (0-9)',
        cumple: RegExp(r'[0-9]').hasMatch(password),
      ),
      _ReglaPassword(
        etiqueta: 'Al menos un símbolo (!@#\$%...)',
        cumple: RegExp(r'[^A-Za-z0-9\s]').hasMatch(password),
      ),
      if (confirmarPassword != null)
        _ReglaPassword(
          etiqueta: 'La confirmación coincide exactamente',
          cumple: password.isNotEmpty && password == confirmarPassword,
        ),
      if (passwordActualParaComparar != null)
        _ReglaPassword(
          etiqueta: 'Diferente a la contraseña actual',
          cumple: password.isNotEmpty &&
              passwordActualParaComparar!.trim().isNotEmpty &&
              password != passwordActualParaComparar,
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD9E2E7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Requisitos de contraseña en tiempo real:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          ...reglas.map((regla) {
            final color = regla.cumple ? Colors.green.shade800 : Colors.blueGrey.shade700;
            final icono =
                regla.cumple ? Icons.check_circle_rounded : Icons.schedule_rounded;
            final colorIcono =
                regla.cumple ? Colors.green.shade700 : Colors.amber.shade800;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icono, size: 15, color: colorIcono),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      regla.etiqueta,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ReglaPassword {
  const _ReglaPassword({required this.etiqueta, required this.cumple});
  final String etiqueta;
  final bool cumple;
}

class FormValidationSummaryBanner extends StatelessWidget {
  const FormValidationSummaryBanner({
    required this.totalPendientes,
    this.sinCambios = false,
    this.textoListo = 'Todos los campos cumplen las validaciones.',
    super.key,
  });

  final int totalPendientes;
  final bool sinCambios;
  final String textoListo;

  @override
  Widget build(BuildContext context) {
    if (totalPendientes > 0) {
      final sufijo =
          totalPendientes == 1 ? 'validación pendiente' : 'validaciones pendientes';
      return Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, size: 17, color: Colors.amber.shade900),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Estado del formulario ($totalPendientes $sufijo): Completa o corrige los datos indicados para continuar.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.amber.shade900,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (sinCambios) {
      return Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, size: 17, color: Color(0xFF475569)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tus datos están completos. Modifica algún campo si deseas guardar cambios.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 17, color: Colors.green.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              textoListo,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.green.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
