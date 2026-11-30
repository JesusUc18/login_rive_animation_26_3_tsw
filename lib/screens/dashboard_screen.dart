import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/screens/product_actions.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';
import 'package:login_rive_animation_26_3_tsw/theme/theme_controller.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/inventory_widgets.dart';

// Resumen de la tienda: métricas, productos que necesitan atención
// y cómo está repartido el inventario por categoría.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenInventory});

  /// Cambia a la pestaña Inventario (alertsOnly = mostrar solo alertas)
  final void Function({bool alertsOnly}) onOpenInventory;

  static const _weekdays = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  static const _months = [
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

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _today() {
    final d = DateTime.now();
    return '${_weekdays[d.weekday - 1]} ${d.day} de ${_months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumen'),
        actions: const [ThemeToggleButton()],
      ),
      body: ListenableBuilder(
        listenable: inventoryStore,
        builder: (context, _) => _buildBody(context, inventoryStore),
      ),
    );
  }

  Widget _buildBody(BuildContext context, InventoryStore store) {
    if (!store.loadedOnce && store.loading) return const _DashboardSkeleton();

    if (store.hasError && store.products.isEmpty) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'Servidor no disponible',
        message: 'Revisa que el backend esté encendido e inténtalo de nuevo.',
        onAction: store.load,
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName?.isNotEmpty ?? false)
        ? user!.displayName!.split(' ').first
        : (user?.email?.split('@').first ?? '');
    final alerts = store.alerts;

    return RefreshIndicator(
      onRefresh: store.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // Saludo
          Text(
            name.isEmpty ? _greeting() : '${_greeting()}, $name',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Así va tu tienda hoy, ${_today()}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),

          // Métricas principales (2 x 2)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              _StatTile(
                icon: Icons.inventory_2_outlined,
                label: 'Productos',
                value: '${store.products.length}',
                caption: '${store.activeCount} activos',
                onTap: () => onOpenInventory(),
              ),
              _StatTile(
                icon: Icons.stacked_bar_chart_rounded,
                label: 'Unidades',
                value: '${store.totalUnits}',
                caption: 'en existencia',
                onTap: () => onOpenInventory(),
              ),
              _StatTile(
                icon: Icons.payments_outlined,
                label: 'Valor del inventario',
                value: formatPrice(store.inventoryValue),
                caption: 'precio × stock',
              ),
              _StatTile(
                icon: Icons.warning_amber_rounded,
                label: 'Alertas de stock',
                value: '${alerts.length}',
                caption: store.outOfStockCount > 0
                    ? '${store.outOfStockCount} agotados'
                    : 'menos de ${Product.lowStockLimit} u.',
                accent: alerts.isEmpty
                    ? AppTheme.success(context)
                    : AppTheme.warning(context),
                onTap: alerts.isEmpty
                    ? null
                    : () => onOpenInventory(alertsOnly: true),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Acciones rápidas
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => openProductForm(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nuevo producto'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => onOpenInventory(),
                  icon: const Icon(Icons.grid_view_rounded),
                  label: const Text('Ver inventario'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Productos que requieren atención
          SectionHeader(
            title: 'Requieren atención',
            actionLabel: alerts.length > 5 ? 'Ver todos' : null,
            onAction: () => onOpenInventory(alertsOnly: true),
          ),
          if (alerts.isEmpty)
            _AllGoodCard()
          else
            Card(
              child: Column(
                children: [
                  for (final (i, p) in alerts.take(5).indexed) ...[
                    if (i > 0) const Divider(height: 1, indent: 72),
                    _AlertTile(
                      product: p,
                      onTap: () => showProductDetail(context, p),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Reparto por categoría
          if (store.products.isNotEmpty) ...[
            const SectionHeader(title: 'Inventario por categoría'),
            _CategoryBreakdown(store: store),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    this.accent,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final Color? accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = accent ?? scheme.primary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: color),
                  ),
                  const Spacer(),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 44,
          height: 44,
          child: ProductImage(url: product.imageUrl, iconSize: 20),
        ),
      ),
      title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(product.categoryName ?? 'Sin categoría'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${product.stock} u.',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          StockBadge(product: product, solid: false),
        ],
      ),
    );
  }
}

class _AllGoodCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = AppTheme.success(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.verified_rounded, color: green, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Todo en orden: ningún producto tiene poco stock.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.store});

  final InventoryStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Unidades por categoría, de la que tiene más a la que tiene menos
    final rows = [
      for (final entry in store.categories.entries)
        (
          name: entry.value,
          products: store.products.where((p) => p.categoryId == entry.key),
        ),
    ];
    final units = {
      for (final r in rows) r.name: r.products.fold(0, (s, p) => s + p.stock),
    };
    rows.sort((a, b) => units[b.name]!.compareTo(units[a.name]!));
    final maxUnits = units.values.fold(1, (m, u) => u > m ? u : m);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          children: [
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            r.name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${r.products.length} prod. · ${units[r.name]} u.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: units[r.name]! / maxUnits,
                        minHeight: 8,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const SkeletonBox(height: 28, width: 220, radius: 8),
        const SizedBox(height: 8),
        const SkeletonBox(height: 16, width: 180, radius: 8),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: List.generate(4, (_) => const SkeletonBox()),
        ),
        const SizedBox(height: 16),
        const SkeletonBox(height: 220),
      ],
    );
  }
}
