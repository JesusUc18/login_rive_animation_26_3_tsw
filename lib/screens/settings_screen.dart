import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';
import 'package:login_rive_animation_26_3_tsw/screens/login_screen.dart';
import 'package:login_rive_animation_26_3_tsw/services/auth_service.dart';
import 'package:login_rive_animation_26_3_tsw/services/server_config.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/state/sales_store.dart';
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
    final providerIds = user?.providerData.map((p) => p.providerId) ?? [];
    final provider = providerIds.contains('google.com')
        ? 'Google'
        : providerIds.contains('facebook.com')
        ? 'Facebook'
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
            const SizedBox(height: 12),
            // Dirección del backend (cable USB o Tailscale)
            Card(
              child: ValueListenableBuilder<String>(
                valueListenable: ServerConfig.url,
                builder: (context, url, _) => ListTile(
                  leading: const Icon(Icons.dns_rounded),
                  title: const Text('Servidor'),
                  subtitle: Text(url),
                  trailing: const Icon(Icons.edit_rounded),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => const _ServerDialog(),
                  ),
                ),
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

// Diálogo para cambiar la dirección del backend y probar la conexión
class _ServerDialog extends StatefulWidget {
  const _ServerDialog();

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

enum _TestState { idle, testing, ok, failed }

class _ServerDialogState extends State<_ServerDialog> {
  late final _ctrl = TextEditingController(text: ServerConfig.url.value);
  _TestState _test = _TestState.idle;
  String? _error;

  Future<void> _probar() async {
    if (!_validate()) return;
    setState(() => _test = _TestState.testing);
    final ok = await ServerConfig.test(_ctrl.text);
    if (!mounted) return;
    setState(() => _test = ok ? _TestState.ok : _TestState.failed);
  }

  bool _validate() {
    final valid = ServerConfig.isValid(_ctrl.text);
    setState(() => _error = valid ? null : 'Dirección inválida');
    return valid;
  }

  Future<void> _guardar() async {
    if (!_validate()) return;
    await ServerConfig.save(_ctrl.text);
    // Recargar datos con la nueva dirección
    inventoryStore.load();
    salesStore.load();
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Servidor: ${ServerConfig.url.value}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final (IconData? icon, Color? color, String? text) = switch (_test) {
      _TestState.ok => (
        Icons.check_circle_rounded,
        AppTheme.success(context),
        'Conectado',
      ),
      _TestState.failed => (
        Icons.error_rounded,
        scheme.error,
        'No responde. Revisa que el backend y Tailscale estén encendidos.',
      ),
      _ => (null, null, null),
    };

    return AlertDialog(
      title: const Text('Servidor'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Con cable usa localhost. Sin cable, escribe la IP de Tailscale '
            'de la laptop (100.x.x.x).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ctrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: 'Dirección',
              hintText: '100.x.x.x:8090',
              errorText: _error,
              prefixIcon: const Icon(Icons.dns_rounded),
            ),
            onChanged: (_) => setState(() => _test = _TestState.idle),
            onSubmitted: (_) => _probar(),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.usb_rounded, size: 18),
                label: const Text('Cable USB'),
                onPressed: () => setState(() {
                  _ctrl.text = ServerConfig.defaultUrl;
                  _test = _TestState.idle;
                }),
              ),
              ActionChip(
                avatar: _test == _TestState.testing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_tethering_rounded, size: 18),
                label: const Text('Probar'),
                onPressed: _test == _TestState.testing ? null : _probar,
              ),
            ],
          ),
          if (text != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(text, style: TextStyle(color: color)),
                  ),
                ],
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }
}
