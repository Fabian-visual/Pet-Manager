import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';

class LugarMascota {
  final String nombre;
  final String categoria;
  final String descripcion;
  final String emoji;
  final String busquedaMaps;
  final IconData icono;
  final Color color;

  const LugarMascota({
    required this.nombre,
    required this.categoria,
    required this.descripcion,
    required this.emoji,
    required this.busquedaMaps,
    required this.icono,
    required this.color,
  });
}

const _categorias = [
  (
    id: 'todas',
    label: 'Todas',
    icono: Icons.search,
    emoji: '🗺️',
    busqueda: 'servicios para mascotas',
    color: AppTheme.primaryColor,
  ),
  (
    id: 'veterinaria',
    label: 'Veterinarias',
    icono: Icons.local_hospital_outlined,
    emoji: '🏥',
    busqueda: 'veterinaria',
    color: Color(0xFFE53935),
  ),
  (
    id: 'peluqueria',
    label: 'Peluquerías',
    icono: Icons.content_cut_outlined,
    emoji: '✂️',
    busqueda: 'peluqueria canina',
    color: Color(0xFF8E24AA),
  ),
  (
    id: 'tienda',
    label: 'Tiendas',
    icono: Icons.shopping_bag_outlined,
    emoji: '🛍️',
    busqueda: 'tienda de mascotas',
    color: Color(0xFF00897B),
  ),
  (
    id: 'parque',
    label: 'Parques',
    icono: Icons.park_outlined,
    emoji: '🌳',
    busqueda: 'parque para perros',
    color: Color(0xFF43A047),
  ),
  (
    id: 'hotel',
    label: 'Hoteles',
    icono: Icons.hotel_outlined,
    emoji: '🏨',
    busqueda: 'hotel para mascotas',
    color: Color(0xFFF4511E),
  ),
  (
    id: 'farmacia',
    label: 'Farmacias',
    icono: Icons.medication_outlined,
    emoji: '💊',
    busqueda: 'farmacia veterinaria',
    color: Color(0xFF1E88E5),
  ),
];

class LugaresMascotasScreen extends ConsumerStatefulWidget {
  const LugaresMascotasScreen({super.key});

  @override
  ConsumerState<LugaresMascotasScreen> createState() =>
      _LugaresMascotasScreenState();
}

class _LugaresMascotasScreenState
    extends ConsumerState<LugaresMascotasScreen> {
  String _categoriaSeleccionada = 'todas';

  ({
    String id,
    String label,
    IconData icono,
    String emoji,
    String busqueda,
    Color color,
  }) get _catActual =>
      _categorias.firstWhere((c) => c.id == _categoriaSeleccionada);

  void _abrirEnMaps(String busqueda) {
    final query = Uri.encodeComponent('$busqueda cerca de mí');
    launchUrl(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$query'),
      mode: LaunchMode.externalApplication,
    );
  }

  void _abrirTodosEnMaps() {
    _abrirEnMaps(_catActual.busqueda);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          
          SliverAppBar(
            expandedHeight: 160,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor,
                      AppTheme.primaryColor.withValues(alpha: 0.7),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        const Text(
                          '📍 Lugares para Mascotas',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Encuentra veterinarias, parques, tiendas y más',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              title: const Text(
                'Lugares',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              titlePadding: const EdgeInsets.only(left: 16, bottom: 14),
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: 60,
              child: ListView.separated(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                scrollDirection: Axis.horizontal,
                itemCount: _categorias.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final cat = _categorias[i];
                  final selected = cat.id == _categoriaSeleccionada;
                  return FilterChip(
                    selected: selected,
                    label: Text(cat.label),
                    avatar:
                        Text(cat.emoji, style: const TextStyle(fontSize: 14)),
                    onSelected: (_) =>
                        setState(() => _categoriaSeleccionada = cat.id),
                    selectedColor: cat.color,
                    backgroundColor: isDark
                        ? Colors.white10
                        : cat.color.withValues(alpha: 0.1),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : cat.color,
                      fontWeight: FontWeight.w600,
                    ),
                    showCheckmark: false,
                  );
                },
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _TarjetaBusquedaPrincipal(
                categoria: _catActual,
                onBuscar: _abrirTodosEnMaps,
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Búsquedas rápidas',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 1.6,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    children: _categorias
                        .where((c) => c.id != 'todas')
                        .map((cat) => _CeldaRapida(
                              cat: cat,
                              onTap: () => _abrirEnMaps(cat.busqueda),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: _SeccionConsejos()),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _TarjetaBusquedaPrincipal extends StatelessWidget {
  final ({
    String id,
    String label,
    IconData icono,
    String emoji,
    String busqueda,
    Color color,
  }) categoria;
  final VoidCallback onBuscar;

  const _TarjetaBusquedaPrincipal({
    required this.categoria,
    required this.onBuscar,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            categoria.color,
            categoria.color.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: categoria.color.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(categoria.emoji, style: const TextStyle(fontSize: 48)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  categoria.label == 'Todas'
                      ? 'Todos los servicios'
                      : categoria.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Abre Google Maps con los resultados cerca de ti',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: onBuscar,
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: const Text('Buscar cerca'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: categoria.color,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    textStyle:
                        const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CeldaRapida extends StatelessWidget {
  final ({
    String id,
    String label,
    IconData icono,
    String emoji,
    String busqueda,
    Color color,
  }) cat;
  final VoidCallback onTap;

  const _CeldaRapida({required this.cat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark
              ? cat.color.withValues(alpha: 0.15)
              : cat.color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: cat.color.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Row(
          children: [
            Text(cat.emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    cat.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: cat.color,
                    ),
                  ),
                  Text(
                    'Ver en Maps',
                    style: TextStyle(
                      fontSize: 11,
                      color: cat.color.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios,
                size: 12, color: cat.color.withValues(alpha: 0.5)),
          ],
        ),
      ),
    );
  }
}

class _SeccionConsejos extends StatelessWidget {
  const _SeccionConsejos();

  @override
  Widget build(BuildContext context) {
    const consejos = [
      (
        emoji: '🔍',
        titulo: 'Busca con precisión',
        texto:
            'Al abrir Maps, activa tu ubicación GPS para que los resultados sean más precisos.',
      ),
      (
        emoji: '⭐',
        titulo: 'Revisa las reseñas',
        texto:
            'Antes de visitar, lee las reseñas de otros dueños de mascotas en Google Maps.',
      ),
      (
        emoji: '📞',
        titulo: 'Llama primero',
        texto:
            'Muchas veterinarias requieren cita previa. Siempre llama antes de ir con tu mascota.',
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '💡 Consejos útiles',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 12),
          ...consejos.map(
            (c) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.emoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.titulo,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.texto,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
