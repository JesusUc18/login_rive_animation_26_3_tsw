import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';

/// Animación Lottie de éxito (círculo + palomita + confeti).
/// Toma el verde de la app para verse bien en modo claro y oscuro.
class SuccessCheck extends StatelessWidget {
  const SuccessCheck({super.key, this.size = 140});

  static const asset = 'assets/animations/success_check.json';

  final double size;

  @override
  Widget build(BuildContext context) {
    final green = AppTheme.success(context);
    return Lottie.asset(
      asset,
      width: size,
      height: size,
      repeat: false,
      // Cambia el color de las capas "circle" y "ring" del archivo Lottie
      delegates: LottieDelegates(
        values: [
          ValueDelegate.color(const ['circle', '**'], value: green),
          ValueDelegate.strokeColor(const ['ring', '**'], value: green),
        ],
      ),
    );
  }
}

/// Muestra la animación de éxito con un mensaje y se cierra sola.
Future<void> showSuccessAnimation(BuildContext context, String message) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, _, _) => _SuccessDialog(message: message),
    transitionBuilder: (_, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(
        scale: Tween(
          begin: 0.9,
          end: 1.0,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
        child: child,
      ),
    ),
  );
}

class _SuccessDialog extends StatefulWidget {
  const _SuccessDialog({required this.message});

  final String message;

  @override
  State<_SuccessDialog> createState() => _SuccessDialogState();
}

class _SuccessDialogState extends State<_SuccessDialog> {
  @override
  void initState() {
    super.initState();
    // La animación dura 1.5 s; dejamos un momento para leer el mensaje
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 20, 32, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SuccessCheck(),
              Text(
                widget.message,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
