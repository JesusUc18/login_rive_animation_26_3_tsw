import 'package:flutter/material.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/models/sale.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/state/sales_store.dart';
import 'package:login_rive_animation_26_3_tsw/theme/app_theme.dart';
import 'package:login_rive_animation_26_3_tsw/widgets/inventory_widgets.dart';

const _months = [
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
const _weekdays = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

String _time(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'a. m.' : 'p. m.'}';
}

/// "Hoy", "Ayer" o "lunes 28 de noviembre"
String dayLabel(DateTime d) {
  final today = DateTime.now();
  final day = DateTime(d.year, d.month, d.day);
  final diff = DateTime(today.year, today.month, today.day).difference(day);
  if (diff.inDays == 0) return 'Hoy';
  if (diff.inDays == 1) return 'Ayer';
  final year = d.year == today.year ? '' : ' de ${d.year}';
  return '${_weekdays[d.weekday - 1]} ${d.day} de ${_months[d.month - 1]}$year';
}

String _productName(int id) =>
    inventoryStore.byId(id)?.name ?? 'Producto #$id (eliminado)';

// Historial de ventas agrupado por día
class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key, required this.onGoSell});

  final VoidCallback onGoSell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ventas')),
      body: ListenableBuilder(
        listenable: Listenable.merge([salesStore, inventoryStore]),
        builder: (context, _) => _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final store = salesStore;
    if (!store.loadedOnce && store.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (store.hasError && store.sales.isEmpty) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'Servidor no disponible',
        message: 'Revisa que el backend esté encendido e inténtalo de nuevo.',
        onAction: store.load,
      );
    }
    if (store.sales.isEmpty) {
      return MessageView(
        icon: Icons.receipt_long_outlined,
        title: 'Aún no hay ventas',
        message: 'Cuando cobres una venta aparecerá aquí.',
        onAction: onGoSell,
        actionLabel: 'Ir a vender',
        actionIcon: Icons.point_of_sale_rounded,
      );
    }

    // Agrupar por día (la lista ya viene de la más reciente a la más vieja)
    final groups = <String, List<Sale>>{};
    for (final s in store.sales) {
      groups.putIfAbsent(dayLabel(s.date), () => []).add(s);
    }

    return RefreshIndicator(
      onRefresh: store.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _TodaySummary(sales: store.today),
          for (final entry in groups.entries) ...[
            const SizedBox(height: 12),
            _DayHeader(label: entry.key, sales: entry.value),
            Card(
              child: Column(
                children: [
                  for (final (i, sale) in entry.value.indexed) ...[
                    if (i > 0) const Divider(height: 1, indent: 72),
                    _SaleTile(sale: sale),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TodaySummary extends StatelessWidget {
  const _TodaySummary({required this.sales});

  final List<Sale> sales;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = sales.fold(0.0, (s, x) => s + x.total);
    final cash = sales.where((s) => s.isCash).fold(0.0, (s, x) => s + x.total);
    final units = sales.fold(0, (s, x) => s + x.units);

    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.accentGradient(context),
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow(context, color: BearColors.scarfDeep),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vendido hoy',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatPrice(total),
              style: theme.textTheme.displaySmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              stat('ventas', '${sales.length}'),
              stat('artículos', '$units'),
              stat('en efectivo', formatPrice(cash)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label, required this.sales});

  final String label;
  final List<Sale> sales;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = sales.fold(0.0, (s, x) => s + x.total);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label[0].toUpperCase() + label.substring(1),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '${sales.length} · ${formatPrice(total)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SaleTile extends StatelessWidget {
  const _SaleTile({required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final names = sale.items.map((i) => _productName(i.productId)).join(', ');

    return ListTile(
      onTap: () => _showSaleDetail(context, sale),
      leading: CircleAvatar(
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        child: Icon(
          sale.isCash ? Icons.payments_outlined : Icons.credit_card_rounded,
        ),
      ),
      title: Text(names, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${_time(sale.date)} · '
        '${sale.units == 1 ? '1 artículo' : '${sale.units} artículos'}',
      ),
      trailing: Text(
        formatPrice(sale.total),
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// Detalle de la venta tipo "ticket"
void _showSaleDetail(BuildContext context, Sale sale) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;

      Widget row(
        String label,
        String value, {
        bool bold = false,
        Color? color,
      }) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
            Text(
              value,
              style:
                  (bold
                          ? theme.textTheme.titleLarge
                          : theme.textTheme.bodyLarge)
                      ?.copyWith(
                        fontWeight: bold ? FontWeight.w900 : null,
                        color: color,
                      ),
            ),
          ],
        ),
      );

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              sale.id == null ? 'Venta' : 'Venta #${sale.id}',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${dayLabel(sale.date)}, ${_time(sale.date)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 28),
            for (final item in sale.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${item.quantity}×',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _productName(item.productId),
                            style: theme.textTheme.bodyLarge,
                          ),
                          if (item.quantity > 0)
                            Text(
                              '${formatPrice(item.total / item.quantity)} c/u',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      formatPrice(item.total),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 28),
            row('Total', formatPrice(sale.total), bold: true),
            row('Forma de pago', sale.isCash ? 'Efectivo' : 'Tarjeta'),
            if (sale.received != null) ...[
              row('Recibido', formatPrice(sale.received!)),
              row(
                'Cambio',
                formatPrice(sale.change ?? 0),
                color: AppTheme.success(context),
              ),
            ],
          ],
        ),
      );
    },
  );
}
