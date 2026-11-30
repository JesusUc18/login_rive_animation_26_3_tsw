import 'package:flutter/material.dart';
import 'package:login_rive_animation_26_3_tsw/screens/dashboard_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/pos_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/products_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/sales_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/settings_screen.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/state/sales_store.dart';

// Pestañas de la barra inferior:
// 0 Resumen · 1 Vender · 2 Ventas · 3 Inventario · 4 Ajustes
const _sellTab = 1;
const _salesTab = 2;
const _inventoryTab = 3;

// Pantalla principal después del login. IndexedStack conserva el estado
// de cada pestaña (búsqueda, filtros, carrito, scroll) al cambiar entre ellas.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // Después del login se entra directo al catálogo (Inventario)
  int _index = _inventoryTab;

  @override
  void initState() {
    super.initState();
    inventoryStore.load();
    salesStore.load();
  }

  void _go(int tab) => setState(() => _index = tab);

  void _openInventory({bool alertsOnly = false}) {
    inventoryStore.setAlertsOnly(alertsOnly);
    _go(_inventoryTab);
  }

  // Badge con número sobre el icono de la pestaña
  Widget _badged(IconData icon, int count) => Badge(
    isLabelVisible: count > 0,
    label: Text('$count'),
    child: Icon(icon),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(
            onOpenInventory: _openInventory,
            onOpenSales: () => _go(_salesTab),
            onSell: () => _go(_sellTab),
          ),
          const PosScreen(),
          SalesScreen(onGoSell: () => _go(_sellTab)),
          const ProductsScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: Listenable.merge([inventoryStore, cartStore]),
        builder: (context, _) {
          final alerts = inventoryStore.alerts.length;
          final inCart = cartStore.units;
          return DecoratedBox(
            // Sombra suave hacia arriba para separar la barra del contenido
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.shadow
                      .withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _go,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.space_dashboard_outlined),
                  selectedIcon: Icon(Icons.space_dashboard_rounded),
                  label: 'Resumen',
                ),
                NavigationDestination(
                  icon: _badged(Icons.point_of_sale_outlined, inCart),
                  selectedIcon: _badged(Icons.point_of_sale_rounded, inCart),
                  label: 'Vender',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: 'Ventas',
                ),
                NavigationDestination(
                  icon: _badged(Icons.inventory_2_outlined, alerts),
                  selectedIcon: _badged(Icons.inventory_2_rounded, alerts),
                  label: 'Inventario',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: 'Ajustes',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
