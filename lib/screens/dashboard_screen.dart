import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:login_rive_animation_26_3_tsw/services/auth_service.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/screens/product_actions.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/state/sales_store.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';
import 'package:login_rive_animation_26_3_tsw/theme/theme_controller.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/inventory_widgets.dart';

// Resumen de la tienda: métricas, productos que necesitan atención
// y cómo está repartido el inventario por categoría.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenInventory,
    required this.onOpenSales,
    required this.onSell,
  });

  /// Cambia a la pestaña Inventario (alertsOnly = mostrar solo alertas)
  final void Function({bool alertsOnly}) onOpenInventory;

  /// Cambia a la pestaña Ventas (historial)
  final VoidCallback onOpenSales;

  /// Cambia a la pestaña Vender
  final VoidCallback onSell;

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
      body: ListenableBuilder(
        listenable: inventoryStore,
        builder: (context, _) => _buildBody(context, inventoryStore),
      ),
    );
  }

  Widget _buildBody(BuildContext context, InventoryStore store) {
    if (!store.loadedOnce && store.loading) {
      return const SafeArea(child: _DashboardSkeleton());
    }

    if (store.hasError && store.products.isEmpty) {
      return SafeArea(
        child: MessageView(
          icon: Icons.cloud_off_rounded,
          title: 'Servidor no disponible',
          message: 'Revisa que el backend esté encendido e inténtalo de nuevo.',
          onAction: store.load,
        ),
      );
    }

    final user = AuthService.currentUser;
    final name = (user?.displayName?.isNotEmpty ?? false)
        ? user!.displayName!.split(' ').first
        : (user?.email?.split('@').first ?? '');
    final alerts = store.alerts;

    return RefreshIndicator(
      onRefresh: () => Future.wait([store.load(), salesStore.load()]),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _Hero(
            greeting: _greeting(),
            name: name,
            date: _today(),
            photoUrl: user?.photoURL,
          ),
          // El contenido sube un poco para "montarse" sobre el encabezado
          Transform.translate(
            offset: const Offset(0, -44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListenableBuilder(
                    listenable: salesStore,
                    builder: (context, _) =>
                        _TodaySalesCard(onTap: onOpenSales),
                  ),
                  const SizedBox(height: 16),

                  // Accesos rápidos
                  Row(
                    children: [
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.point_of_sale_rounded,
                          label: 'Nueva\nventa',
                          color: Theme.of(context).colorScheme.secondary,
                          onTap: onSell,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.add_box_rounded,
                          label: 'Agregar\nproducto',
                          color: Theme.of(context).colorScheme.primary,
                          onTap: () => openProductForm(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.receipt_long_rounded,
                          label: 'Ver\nventas',
                          color: AppTheme.success(context),
                          onTap: onOpenSales,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Métricas principales (2 x 2)
                  const SectionHeader(title: 'Tu inventario'),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.3,
                    children: [
                      _StatTile(
                        icon: Icons.inventory_2_rounded,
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
                        icon: Icons.savings_rounded,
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
                      clipBehavior: Clip.antiAlias,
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
                  const SizedBox(height: 12),

                  // Reparto por categoría
                  if (store.products.isNotEmpty) ...[
                    const SectionHeader(title: 'Inventario por categoría'),
                    _CategoryBreakdown(store: store),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Encabezado con degradado azul del oso, saludo y foto del usuario
class _Hero extends StatelessWidget {
  const _Hero({
    required this.greeting,
    required this.name,
    required this.date,
    this.photoUrl,
  });

  final String greeting;
  final String name;
  final String date;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final top = MediaQuery.paddingOf(context).top;
    const white = Colors.white;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // iconos claros en la barra de estado
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.heroGradient(context),
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(32),
          ),
        ),
        child: Stack(
          children: [
            // Círculos decorativos (como orejitas de oso)
            Positioned(
              right: -30,
              top: -20,
              child: _Blob(size: 150, opacity: 0.10),
            ),
            Positioned(
              right: 70,
              top: top + 4,
              child: _Blob(size: 46, opacity: 0.08),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 14, 12, 68),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: const BoxDecoration(
                      color: white,
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: BearColors.furMid,
                      foregroundImage: photoUrl == null
                          ? null
                          : NetworkImage(photoUrl!),
                      child: name.isEmpty
                          ? const Icon(
                              Icons.storefront_rounded,
                              color: BearColors.blueDark,
                            )
                          : Text(
                              name[0].toUpperCase(),
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: BearColors.blueDark,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greeting,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: white.withValues(alpha: 0.85),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          name.isEmpty ? 'Tu tienda' : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          date[0].toUpperCase() + date.substring(1),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const IconTheme(
                    data: IconThemeData(color: white),
                    child: ThemeToggleButton(),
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

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: opacity),
    ),
  );
}

/// Botón cuadrado de acceso rápido
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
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
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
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

/// Tarjeta "Vendido hoy" (color bufanda); abre el historial
class _TodaySalesCard extends StatelessWidget {
  const _TodaySalesCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const white = Colors.white;
    final count = salesStore.today.length;
    final last = salesStore.today.isEmpty ? null : salesStore.today.first;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppTheme.accentGradient(context),
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow(context, color: BearColors.scarfDeep),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 14, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.trending_up_rounded,
                            size: 18,
                            color: white.withValues(alpha: 0.9),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Vendido hoy',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatPrice(salesStore.todayTotal),
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Text(
                        count == 0
                            ? 'Aún no hay ventas hoy'
                            : '${count == 1 ? '1 venta' : '$count ventas'}'
                                  ' · última por ${formatPrice(last!.total)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: white.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.chevron_right_rounded, color: white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
