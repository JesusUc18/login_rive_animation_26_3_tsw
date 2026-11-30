import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';
import 'package:login_rive_animation_26_3_tsw/screens/login_screen.dart';
import 'package:login_rive_animation_26_3_tsw/services/auth_service.dart';
import 'package:login_rive_animation_26_3_tsw/theme/theme_controller.dart';

// Pantalla de Configuración con el gafete del usuario autenticado
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _onLogout(BuildContext context) async {
    await AuthService.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  static String _formatDate(DateTime? date) {
    if (date == null) return 'Desconocida';
    const months = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    final d = date.toLocal();
    final mm = d.minute.toString().padLeft(2, '0');
    return '${d.day} de ${months[d.month - 1]} de ${d.year}, ${d.hour}:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final email = user?.email ?? 'Sin correo';
    final name = user?.displayName;
    final photoUrl = user?.photoURL;
    final provider =
        user?.providerData.any((p) => p.providerId == 'google.com') == true
        ? 'Google'
        : 'Correo y contraseña';

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            // Gafete de perfil
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  // Encabezado del gafete: degradado azul, cinta y ranura
                  SizedBox(
                    height: 168,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          height: 118,
                          decoration: BoxDecoration(
                            gradient: AppTheme.heroGradient(context),
                          ),
                        ),
                        // Cinta del gafete (color bufanda)
                        Container(
                          width: 64,
                          height: 22,
                          decoration: BoxDecoration(
                            gradient: AppTheme.accentGradient(context),
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(10),
                            ),
                          ),
                        ),
                        // Ranura
                        Positioned(
                          top: 32,
                          child: Container(
                            width: 46,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 50,
                          child: Text(
                            'GAFETE',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.white,
                              letterSpacing: 6,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        // Foto con borde blanco, montada sobre el degradado
                        Positioned(
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: theme.cardTheme.color,
                              shape: BoxShape.circle,
                            ),
                            child: CircleAvatar(
                              radius: 44,
                              backgroundColor: scheme.primaryContainer,
                              foregroundImage: photoUrl != null
                                  ? NetworkImage(photoUrl)
                                  : null,
                              child: Text(
                                email.isNotEmpty ? email[0].toUpperCase() : '?',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: Column(
                      children: [
                        if (name != null && name.isNotEmpty)
                          Text(
                            name,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        Text(
                          email,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Encargado(a) de tienda',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSecondaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 24),
                  _InfoTile(
                    icon: Icons.fingerprint_rounded,
                    label: 'UID',
                    value: user?.uid ?? '—',
                    copyable: true,
                  ),
                  _InfoTile(
                    icon: Icons.event_rounded,
                    label: 'Cuenta creada',
                    value: _formatDate(user?.metadata.creationTime),
                  ),
                  _InfoTile(
                    icon: Icons.login_rounded,
                    label: 'Último acceso',
                    value: _formatDate(user?.metadata.lastSignInTime),
                  ),
                  _InfoTile(
                    icon: Icons.verified_user_outlined,
                    label: 'Método de acceso',
                    value: provider,
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Preferencias',
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: themeModeNotifier,
                builder: (context, mode, _) {
                  final isDark =
                      mode == ThemeMode.dark ||
                      (mode == ThemeMode.system &&
                          MediaQuery.platformBrightnessOf(context) ==
                              Brightness.dark);
                  return SwitchListTile(
                    secondary: Icon(
                      isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                    ),
                    title: const Text('Modo noche'),
                    value: isDark,
                    onChanged: (v) => themeModeNotifier.value = v
                        ? ThemeMode.dark
                        : ThemeMode.light,
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.error,
                side: BorderSide(color: scheme.error),
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () => _onLogout(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.copyable = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value, style: const TextStyle(fontSize: 13)),
      trailing: copyable
          ? IconButton(
              tooltip: 'Copiar',
              icon: const Icon(Icons.copy_rounded, size: 20),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('UID copiado')));
              },
            )
          : null,
    );
  }
}
