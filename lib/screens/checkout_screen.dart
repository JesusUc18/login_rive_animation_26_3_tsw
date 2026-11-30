import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/models/sale.dart';
import 'package:login_rive_animation_26_3_tsw/services/product_api.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/state/sales_store.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/inventory_widgets.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/success_animation.dart';

/// Montos rápidos para "¿Con cuánto paga?": exacto, redondeado y billetes
List<double> suggestedPayments(double total) {
  final options = <double>{total};
  final roundTen = (total / 10).ceil() * 10.0;
  if (roundTen > total) options.add(roundTen);
  for (final bill in const [20.0, 50.0, 100.0, 200.0, 500.0, 1000.0]) {
    if (bill > total) options.add(bill);
  }
  return options.take(5).toList();
}

// Cobro: revisar productos, forma de pago, con cuánto paga y el cambio
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _method = Sale.cash;
  final _receivedCtrl = TextEditingController();
  bool _saving = false;

  double? get _received => double.tryParse(_receivedCtrl.text.trim());

  @override
  void initState() {
    super.initState();
    _receivedCtrl.addListener(() => setState(() {}));
    cartStore.addListener(_onCartChanged);
  }

  // Si se quitan todos los productos, regresar a Vender
  void _onCartChanged() {
    if (cartStore.isEmpty && mounted && !_saving) Navigator.pop(context);
  }

  bool get _canCharge {
    if (cartStore.isEmpty || _saving) return false;
    if (_method == Sale.card) return true;
    final r = _received;
    return r != null && r + 0.001 >= cartStore.total;
  }

  Future<void> _charge() async {
    FocusScope.of(context).unfocus();
    final sale = cartStore.toSale(
      paymentMethod: _method,
      received: _method == Sale.cash ? _received : null,
    );
    setState(() => _saving = true);
    try {
      final saved = await salesStore.register(sale);
      cartStore.clear();
      inventoryStore.load(); // el backend ya descontó el stock
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      await showSuccessAnimation(
        context,
        saved.isCash
            ? '¡Venta registrada!\nCambio: ${formatPrice(saved.change ?? 0)}'
            : '¡Venta registrada!\nPagado con tarjeta',
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final noStock = e is ProductApiException && e.statusCode == 409;
      if (noStock) inventoryStore.load();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: Theme.of(context).colorScheme.error,
            content: Text(
              noStock
                  ? 'Ya no hay stock suficiente de algún producto. '
                        'Revisa las cantidades.'
                  : 'No se pudo registrar la venta. Revisa el servidor.',
            ),
          ),
        );
    }
  }

  @override
  void dispose() {
    cartStore.removeListener(_onCartChanged);
    _receivedCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cartStore,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Cobrar')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const SectionHeader(title: 'Productos'),
            Card(
              child: Column(
                children: [
                  for (final (i, line) in cartStore.lines.indexed) ...[
                    if (i > 0) const Divider(height: 1, indent: 16),
                    _CartLineTile(line: line),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _TotalCard(total: cartStore.total, units: cartStore.units),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Forma de pago'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: Sale.cash,
                  icon: Icon(Icons.payments_outlined),
                  label: Text('Efectivo'),
                ),
                ButtonSegment(
                  value: Sale.card,
                  icon: Icon(Icons.credit_card_rounded),
                  label: Text('Tarjeta'),
                ),
              ],
              selected: {_method},
              onSelectionChanged: (s) => setState(() => _method = s.first),
            ),
            if (_method == Sale.cash) ...[
              const SizedBox(height: 20),
              _CashSection(controller: _receivedCtrl, total: cartStore.total),
            ],
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              12 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: BearColors.scarf,
                foregroundColor: Colors.white,
              ),
              onPressed: _canCharge ? _charge : null,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _method == Sale.cash && !_canCharge && !_saving
                    ? 'Escribe con cuánto paga'
                    : 'Registrar venta · ${formatPrice(cartStore.total)}',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({required this.line});

  final CartLine line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Stock más reciente (pudo cambiar al recargar el inventario)
    final product = inventoryStore.byId(line.product.productId) ?? line.product;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 44,
              height: 44,
              child: ProductImage(url: product.imageUrl, iconSize: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${formatPrice(product.price)} c/u · ${formatPrice(line.subtotal)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          // Cantidad: - n +
          IconButton(
            tooltip: line.quantity == 1 ? 'Quitar' : 'Quitar uno',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              line.quantity == 1
                  ? Icons.delete_outline_rounded
                  : Icons.remove_rounded,
            ),
            onPressed: () => cartStore.setQuantity(product, line.quantity - 1),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '${line.quantity}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Agregar uno',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_rounded),
            onPressed: line.quantity < product.stock
                ? () => cartStore.setQuantity(product, line.quantity + 1)
                : null,
          ),
        ],
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total, required this.units});

  final double total;
  final int units;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient(context),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppTheme.softShadow(context),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total a cobrar',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                Text(
                  units == 1 ? '1 artículo' : '$units artículos',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatPrice(total),
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _CashSection extends StatelessWidget {
  const _CashSection({required this.controller, required this.total});

  final TextEditingController controller;
  final double total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final received = double.tryParse(controller.text.trim());
    final diff = received == null ? null : received - total;
    final enough = diff != null && diff >= -0.001;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '¿Con cuánto paga?',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          decoration: const InputDecoration(
            prefixText: '\$ ',
            hintText: '0.00',
          ),
        ),
        const SizedBox(height: 10),
        // Botones rápidos de billetes
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, amount) in suggestedPayments(total).indexed)
              ActionChip(
                label: Text(i == 0 ? 'Exacto' : formatPrice(amount)),
                onPressed: () {
                  controller.text = amount.toStringAsFixed(2);
                  controller.selection = TextSelection.collapsed(
                    offset: controller.text.length,
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        // Cambio (o cuánto falta)
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: diff == null
                ? scheme.surfaceContainerHigh
                : (enough
                      ? AppTheme.success(context).withValues(alpha: 0.14)
                      : scheme.errorContainer),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(
                diff == null
                    ? Icons.calculate_outlined
                    : (enough
                          ? Icons.change_circle_outlined
                          : Icons.error_outline_rounded),
                color: diff == null
                    ? scheme.onSurfaceVariant
                    : (enough ? AppTheme.success(context) : scheme.error),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  diff == null ? 'Cambio' : (enough ? 'Cambio' : 'Faltan'),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                diff == null ? '—' : formatPrice(diff.abs()),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: diff == null
                      ? scheme.onSurfaceVariant
                      : (enough ? AppTheme.success(context) : scheme.error),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
