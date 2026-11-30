import 'package:flutter/material.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/screens/login_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/product_actions.dart';
import 'package:login_rive_animation_26_3_tsw/services/auth_service.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/inventory_widgets.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/voice_search_sheet.dart';

// Formas de ordenar el inventario
enum _SortBy {
  name('Nombre (A-Z)', Icons.sort_by_alpha_rounded),
  stockAsc('Menos stock primero', Icons.inventory_2_outlined),
  priceAsc('Precio: menor a mayor', Icons.arrow_upward_rounded),
  priceDesc('Precio: mayor a menor', Icons.arrow_downward_rounded);

  const _SortBy(this.label, this.icon);
  final String label;
  final IconData icon;
}

// Inventario: catálogo con buscador, filtros y CRUD contra Spring Boot
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  int? _selectedCategory; // null = todas
  _SortBy _sortBy = _SortBy.name;

  List<Product> _filtered(List<Product> products) {
    final list = products.where((p) {
      final matchesCategory =
          _selectedCategory == null || p.categoryId == _selectedCategory;
      final matchesQuery = matchesSearch(p.name, _query);
      final matchesAlerts = !inventoryStore.alertsOnly || p.isLowStock;
      return matchesCategory && matchesQuery && matchesAlerts;
    }).toList();

    switch (_sortBy) {
      case _SortBy.name:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case _SortBy.stockAsc:
        list.sort((a, b) => a.stock.compareTo(b.stock));
      case _SortBy.priceAsc:
        list.sort((a, b) => a.price.compareTo(b.price));
      case _SortBy.priceDesc:
        list.sort((a, b) => b.price.compareTo(a.price));
    }
    return list;
  }

  Future<void> _onVoiceSearch() async {
    FocusScope.of(context).unfocus();
    final text = await showVoiceSearch(context);
    if (text == null || text.isEmpty || !mounted) return;
    _searchCtrl.text = text;
    setState(() => _query = text);
  }

  void _clearFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _selectedCategory = null;
    });
    inventoryStore.setAlertsOnly(false);
  }

  Future<void> _onLogout() async {
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: inventoryStore,
      builder: (context, _) {
        final store = inventoryStore;
        final showFab = store.loadedOnce && !store.hasError;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Inventario'),
            actions: [
              PopupMenuButton<_SortBy>(
                tooltip: 'Ordenar',
                icon: const Icon(Icons.swap_vert_rounded),
                initialValue: _sortBy,
                onSelected: (v) => setState(() => _sortBy = v),
                itemBuilder: (_) => [
                  for (final s in _SortBy.values)
                    PopupMenuItem(
                      value: s,
                      child: ListTile(
                        leading: Icon(s.icon),
                        title: Text(s.label),
                        trailing: s == _sortBy
                            ? const Icon(Icons.check_rounded)
                            : null,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                ],
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                icon: const Icon(Icons.logout_rounded),
                onPressed: _onLogout,
              ),
            ],
          ),
          floatingActionButton: showFab
              ? FloatingActionButton.extended(
                  onPressed: () => openProductForm(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Agregar'),
                )
              : null,
          body: _buildBody(store),
        );
      },
    );
  }

  Widget _buildBody(InventoryStore store) {
    if (!store.loadedOnce && store.loading) return const _GridSkeleton();

    if (store.hasError && store.products.isEmpty) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'Servidor no disponible',
        message: 'Revisa que el backend esté encendido e inténtalo de nuevo.',
        onAction: store.load,
      );
    }

    if (store.products.isEmpty) {
      return MessageView(
        icon: Icons.inventory_2_outlined,
        title: 'Aún no hay productos',
        message: 'Registra tu primer producto para empezar a controlar tu inventario.',
        onAction: () => openProductForm(context),
        actionLabel: 'Agregar producto',
        actionIcon: Icons.add_rounded,
      );
    }

    final categories = store.categories;
    final filtered = _filtered(store.products);
    final scheme = Theme.of(context).colorScheme;
    final hasFilters =
        _query.isNotEmpty || _selectedCategory != null || store.alertsOnly;

    return Column(
      children: [
        // Buscador por nombre
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por nombre',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_query.isNotEmpty)
                    IconButton(
                      tooltip: 'Limpiar',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    ),
                  // Búsqueda por voz
                  IconButton(
                    tooltip: 'Buscar por voz',
                    icon: const Icon(Icons.mic_rounded),
                    color: Theme.of(context).colorScheme.primary,
                    onPressed: _onVoiceSearch,
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ),
        // Filtro de alertas + chips de categoría
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  avatar: const Icon(Icons.warning_amber_rounded, size: 18),
                  label: Text('Alertas (${store.alerts.length})'),
                  selected: store.alertsOnly,
                  showCheckmark: false,
                  onSelected: store.setAlertsOnly,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: VerticalDivider(width: 1, indent: 6, endIndent: 6),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Todas'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
              ),
              for (final entry in categories.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: _selectedCategory == entry.key,
                    onSelected: (selected) => setState(
                      () => _selectedCategory = selected ? entry.key : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Contador de resultados y orden actual
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${filtered.length} de ${store.products.length} productos · ${_sortBy.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              if (hasFilters)
                TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Quitar filtros'),
                ),
            ],
          ),
        ),
        if (store.loading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: RefreshIndicator(
            onRefresh: store.load,
            child: filtered.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 64),
                      Icon(
                        Icons.search_off_rounded,
                        size: 48,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      const Center(child: Text('Ningún producto coincide')),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: _clearFilters,
                          child: const Text('Quitar filtros'),
                        ),
                      ),
                    ],
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 240,
                          mainAxisExtent: 268,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      return _ProductCard(
                        product: product,
                        onTap: () => showProductDetail(context, product),
                        onEdit: () => openProductForm(context, product),
                        onDelete: () => confirmDeleteProduct(context, product),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          // Los productos inactivos se ven atenuados
          opacity: product.active ? 1 : 0.55,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 130,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Imagen desde Supabase Storage
                    ProductImage(url: product.imageUrl),
                    if (product.isLowStock)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: StockBadge(product: product),
                      ),
                    if (!product.active)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Pill(
                          icon: Icons.visibility_off_outlined,
                          label: 'Inactivo',
                          background: scheme.surface,
                          foreground: scheme.onSurface,
                        ),
                      ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: _CardMenu(onEdit: onEdit, onDelete: onDelete),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Pill(
                        icon: Icons.sell_outlined,
                        label: product.categoryName ?? 'Sin categoría',
                        background: scheme.secondaryContainer,
                        foreground: scheme.onSecondaryContainer,
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatPrice(product.price),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${product.stock}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardMenu extends StatelessWidget {
  const _CardMenu({required this.onEdit, required this.onDelete});

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      child: PopupMenuButton<String>(
        tooltip: 'Opciones',
        icon: const Icon(Icons.more_vert_rounded, size: 20),
        onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
        itemBuilder: (_) => [
          const PopupMenuItem(
            value: 'edit',
            child: ListTile(
              leading: Icon(Icons.edit_outlined),
              title: Text('Editar'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: scheme.error),
              title: Text('Eliminar', style: TextStyle(color: scheme.error)),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjetas grises mientras se cargan los productos por primera vez
class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisExtent: 268,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => const SkeletonBox(),
    );
  }
}
