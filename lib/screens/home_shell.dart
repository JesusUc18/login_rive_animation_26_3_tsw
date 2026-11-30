import 'package:flutter/material.dart';
import 'package:login_rive_animation_26_3_tsw/screens/dashboard_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/products_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/settings_screen.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';

// Pantalla principal después del login: barra inferior con
// Resumen, Inventario y Ajustes. IndexedStack conserva el estado de cada
// pestaña (búsqueda, filtros, scroll) al cambiar entre ellas.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // 1 = Inventario: después del login se entra directo al catálogo
  int _index = 1;

  @override
  void initState() {
    super.initState();
    inventoryStore.load();
  }

  void _openInventory({bool alertsOnly = false}) {
    inventoryStore.setAlertsOnly(alertsOnly);
    setState(() => _index = 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onOpenInventory: _openInventory),
          const ProductsScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: inventoryStore,
        builder: (context, _) {
          final alerts = inventoryStore.alerts.length;
          return NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.space_dashboard_outlined),
                selectedIcon: Icon(Icons.space_dashboard_rounded),
                label: 'Resumen',
              ),
              NavigationDestination(
                // Globo con el número de alertas de stock
                icon: Badge(
                  isLabelVisible: alerts > 0,
                  label: Text('$alerts'),
                  child: const Icon(Icons.inventory_2_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: alerts > 0,
                  label: Text('$alerts'),
                  child: const Icon(Icons.inventory_2_rounded),
                ),
                label: 'Inventario',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Ajustes',
              ),
            ],
          );
        },
      ),
    );
  }
}
