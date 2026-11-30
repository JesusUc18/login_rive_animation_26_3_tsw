import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/screens/checkout_screen.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/state/sales_store.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/inventory_widgets.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/voice_search_sheet.dart';

// Punto de venta: se tocan los productos que se lleva el cliente
// y se arma el carrito para cobrar.
class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  int? _selectedCategory;

  void _setQuery(String value) {
    _searchCtrl.text = value;
    setState(() => _query = value);
  }

  Future<void> _onVoiceSearch() async {
    FocusScope.of(context).unfocus();
    final text = await showVoiceSearch(context);
    if (text != null && text.isNotEmpty && mounted) _setQuery(text);
  }

  void _add(Product p) {
    if (cartStore.add(p)) {
      HapticFeedback.selectionClick();
    } else {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              p.isOutOfStock
                  ? '${p.name} está agotado'
                  : 'Solo hay ${p.stock} de ${p.name}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Vaciar el carrito?'),
        content: const Text('Se quitarán todos los productos de esta venta.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
    if (ok == true) cartStore.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([inventoryStore, cartStore]),
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Vender'),
          actions: [
            if (!cartStore.isEmpty)
              IconButton(
                tooltip: 'Vaciar carrito',
                icon: const Icon(Icons.remove_shopping_cart_outlined),
                onPressed: _confirmClear,
              ),
          ],
        ),
        body: _buildBody(),
        bottomNavigationBar: _CartBar(
          onCheckout: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CheckoutScreen()),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final store = inventoryStore;
    if (!store.loadedOnce && store.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (store.hasError && store.products.isEmpty) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'Servidor no disponible',
        message: 'Revisa que el backend esté encendido e inténtalo de nuevo.',
        onAction: store.load,
      );
    }

    // Solo se venden productos activos
    final products =
        store.products
            .where(
              (p) =>
                  p.active &&
                  matchesSearch(p.name, _query) &&
                  (_selectedCategory == null ||
                      p.categoryId == _selectedCategory),
            )
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: '¿Qué se lleva?',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_query.isNotEmpty)
                    IconButton(
                      tooltip: 'Limpiar',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => _setQuery(''),
                    ),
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
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Todo'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
              ),
              for (final entry in store.categories.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: _selectedCategory == entry.key,
                    onSelected: (s) => setState(
                      () => _selectedCategory = s ? entry.key : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: products.isEmpty
              ? const Center(child: Text('Ningún producto coincide'))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 180,
                    mainAxisExtent: 196,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, i) {
                    final p = products[i];
                    return _PosTile(
                      product: p,
                      inCart: cartStore.quantityOf(p),
                      onTap: () => _add(p),
                      onRemoveOne: () =>
                          cartStore.setQuantity(p, cartStore.quantityOf(p) - 1),
                    );
                  },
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

class _PosTile extends StatelessWidget {
  const _PosTile({
    required this.product,
    required this.inCart,
    required this.onTap,
    required this.onRemoveOne,
  });

  final Product product;
  final int inCart;
  final VoidCallback onTap;
  final VoidCallback onRemoveOne;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final soldOut = product.isOutOfStock;
    final left = product.stock - inCart;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        // Borde de color cuando el producto ya está en el carrito
        side: BorderSide(
          color: inCart > 0
              ? scheme.primary
              : scheme.outlineVariant.withValues(alpha: 0.5),
          width: inCart > 0 ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: soldOut ? null : onTap,
        child: Opacity(
          opacity: soldOut ? 0.45 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductImage(url: product.imageUrl, iconSize: 28),
                    if (inCart > 0) ...[
                      // Cantidad en el carrito
                      Positioned(
                        right: 6,
                        top: 6,
                        child: CircleAvatar(
                          radius: 15,
                          backgroundColor: scheme.primary,
                          child: Text(
                            '$inCart',
                            style: TextStyle(
                              color: scheme.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      // Quitar una pieza
                      Positioned(
                        left: 4,
                        top: 4,
                        child: Material(
                          color: scheme.surface.withValues(alpha: 0.9),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Quitar uno',
                            visualDensity: VisualDensity.compact,
                            iconSize: 18,
                            icon: const Icon(Icons.remove_rounded),
                            onPressed: onRemoveOne,
                          ),
                        ),
                      ),
                    ],
                    if (soldOut)
                      Center(
                        child: Pill(
                          icon: Icons.remove_shopping_cart_outlined,
                          label: 'Agotado',
                          background: scheme.error,
                          foreground: scheme.onError,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatPrice(product.price),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          'Quedan $left',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: left <= Product.lowStockLimit
                                ? AppTheme.warning(context)
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra inferior con el resumen del carrito y el botón Cobrar
class _CartBar extends StatelessWidget {
  const _CartBar({required this.onCheckout});

  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final empty = cartStore.isEmpty;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: empty
          ? const SizedBox(width: double.infinity)
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppTheme.accentGradient(context),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppTheme.softShadow(
                      context,
                      color: BearColors.scarfDeep,
                    ),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: onCheckout,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Badge(
                              label: Text('${cartStore.units}'),
                              backgroundColor: Colors.white,
                              textColor: BearColors.scarf,
                              child: Icon(
                                Icons.shopping_cart_rounded,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                formatPrice(cartStore.total),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              'Cobrar',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
