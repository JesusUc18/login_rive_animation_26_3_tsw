import 'package:flutter/material.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/screens/product_form_screen.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/inventory_widgets.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/success_animation.dart';

// Acciones sobre productos que se usan desde el Resumen y desde el Inventario

void showAppMessage(BuildContext context, String text, {bool isError = false}) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? scheme.error : null,
      ),
    );
}

/// Abre el formulario: crear (POST) si product es null, si no editar (PUT)
Future<void> openProductForm(BuildContext context, [Product? product]) async {
  final saved = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => ProductFormScreen(
        product: product,
        categories: inventoryStore.categories,
      ),
    ),
  );
  if (saved != true || !context.mounted) return;
  // Recargar en segundo plano mientras se ve la animación de éxito
  inventoryStore.load();
  await showSuccessAnimation(
    context,
    product == null ? '¡Producto creado!' : '¡Cambios guardados!',
  );
}

/// Pide confirmación y elimina (DELETE)
Future<void> confirmDeleteProduct(BuildContext context, Product product) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.delete_outline_rounded),
      title: const Text('Eliminar producto'),
      content: Text(
        '¿Seguro que quieres eliminar "${product.name}"? '
        'Esta acción no se puede deshacer.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
            minimumSize: const Size(0, 44),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  try {
    await inventoryStore.delete(product);
    if (!context.mounted) return;
    showAppMessage(context, 'Producto eliminado');
  } catch (_) {
    if (!context.mounted) return;
    showAppMessage(context, 'No se pudo eliminar el producto', isError: true);
  }
}

enum _SheetAction { edit, delete }

/// Ficha del producto en una hoja inferior: datos, ajuste rápido de stock,
/// y botones para editar o eliminar.
Future<void> showProductDetail(BuildContext context, Product product) async {
  final action = await showModalBottomSheet<_SheetAction>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _ProductDetailSheet(initial: product),
  );
  if (!context.mounted || action == null) return;

  // Usamos la versión más reciente (pudo cambiar el stock en la hoja)
  final current = inventoryStore.byId(product.productId) ?? product;
  if (action == _SheetAction.edit) {
    await openProductForm(context, current);
  } else {
    await confirmDeleteProduct(context, current);
  }
}

class _ProductDetailSheet extends StatefulWidget {
  const _ProductDetailSheet({required this.initial});

  final Product initial;

  @override
  State<_ProductDetailSheet> createState() => _ProductDetailSheetState();
}

class _ProductDetailSheetState extends State<_ProductDetailSheet> {
  late int _stock = widget.initial.stock;
  bool _saving = false;
  bool _saved = false;
  String? _error;

  void _change(int delta) {
    setState(() {
      _stock = (_stock + delta).clamp(0, 999999);
      _saved = false;
      _error = null;
    });
  }

  Future<void> _saveStock(Product product) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await inventoryStore.setStock(product, _stock);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar. Revisa el servidor.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: inventoryStore,
      builder: (context, _) {
        final product =
            inventoryStore.byId(widget.initial.productId) ?? widget.initial;
        return _buildContent(context, product);
      },
    );
  }

  Widget _buildContent(BuildContext context, Product product) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dirty = _stock != product.stock;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Encabezado: imagen + nombre + etiquetas
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 96,
                  height: 96,
                  child: ProductImage(url: product.imageUrl, iconSize: 32),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill(
                          icon: Icons.sell_outlined,
                          label: product.categoryName ?? 'Sin categoría',
                          background: scheme.secondaryContainer,
                          foreground: scheme.onSecondaryContainer,
                        ),
                        StockBadge(product: product, solid: false),
                        if (!product.active)
                          Pill(
                            icon: Icons.visibility_off_outlined,
                            label: 'Inactivo',
                            background: scheme.surfaceContainerHighest,
                            foreground: scheme.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _InfoBox(
                  label: 'Precio',
                  value: formatPrice(product.price),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InfoBox(
                  label: 'Valor en inventario',
                  value: formatPrice(product.price * _stock),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Ajustar stock',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          // Ajuste rápido de existencias
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Quitar una unidad',
                      onPressed: _stock > 0 ? () => _change(-1) : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            '$_stock',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            dirty ? 'Antes: ${product.stock}' : 'unidades',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Agregar una unidad',
                      onPressed: () => _change(1),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Atajos para recibir mercancía
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final n in const [10, 25, 50])
                      ActionChip(
                        label: Text('+$n'),
                        onPressed: () => _change(n),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: scheme.error)),
          ],
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: dirty
                ? FilledButton.icon(
                    key: const ValueKey('save'),
                    onPressed: _saving ? null : () => _saveStock(product),
                    icon: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Icon(Icons.save_rounded),
                    label: const Text('Guardar stock'),
                  )
                : _saved
                ? Row(
                    key: const ValueKey('saved'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Animación Lottie pequeña al guardar el stock
                      const SuccessCheck(size: 44),
                      const SizedBox(width: 4),
                      Text(
                        'Stock actualizado',
                        style: TextStyle(
                          color: AppTheme.success(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(key: ValueKey('none')),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    side: BorderSide(
                      color: scheme.error.withValues(alpha: 0.6),
                    ),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.pop(context, _SheetAction.delete),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Eliminar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.pop(context, _SheetAction.edit),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
