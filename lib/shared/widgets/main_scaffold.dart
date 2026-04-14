import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;
  const MainScaffold({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;

    int selectedIndex = 0;
    if (location.startsWith('/mascotas')) {
      selectedIndex = 0;
    }
    if (location.startsWith('/salud') || location.startsWith('/lugares')) {
      selectedIndex = 1;
    }
    if (location.startsWith('/razas')) {
      selectedIndex = 2;
    }
    if (location.startsWith('/perfil') ||
        location.startsWith('/familia')) {
      selectedIndex = 3;
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        animationDuration: const Duration(milliseconds: 300),
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              context.go('/mascotas');
            case 1:
              context.go('/lugares');
            case 2:
              context.go('/razas');
            case 3:
              context.go('/perfil');
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: 'Mis Mascotas',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Lugares',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Razas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
