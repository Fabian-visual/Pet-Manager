import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../data/models/mascota_model.dart';
import '../../data/models/historial_model.dart';
import '../providers/mascotas_provider.dart';
import '../../../actividades/presentation/providers/actividades_provider.dart';
import '../../../actividades/data/models/actividad_model.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../shared/services/pdf_export_service.dart';
import '../../../../core/theme/app_theme.dart';

class PerfilMascotaScreen extends ConsumerWidget {
  final String id;
  const PerfilMascotaScreen({required this.id, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascotaAsync = ref.watch(mascotaDetalleProvider(id));

    return mascotaAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (mascota) => _PerfilContent(mascota: mascota),
    );
  }
}

class _PerfilContent extends ConsumerWidget {
  final MascotaModel mascota;
  const _PerfilContent({required this.mascota});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              expandedHeight: 280,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    
                    Hero(
                      tag: 'mascota-${mascota.id}',
                      child: mascota.fotoUrl != null
                          ? CachedNetworkImage(
                              imageUrl: mascota.fotoUrl!,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              color: AppTheme.primaryColor.withValues(alpha: 0.3),
                              child: Center(
                                child: Text(
                                  mascota.especieEnum.emoji,
                                  style: const TextStyle(fontSize: 80),
                                ),
                              ),
                            ),
                    ),
                    
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.2)],
                        ),
                      ),
                    ),
                    
                    Positioned(
                      bottom: 16,
                      left: 16,
                      right: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mascota.nombre,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (mascota.raza != null)
                            Text(
                              '${mascota.especieEnum.emoji} ${mascota.raza} · ${mascota.edadTexto}',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 15),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.smart_toy_outlined, color: Colors.white),
                  tooltip: 'Preguntar a VetBot',
                  onPressed: () => context.goNamed(
                    'chat-ia',
                    pathParameters: {'id': mascota.id},
                    queryParameters: {
                      'nombre': mascota.nombre,
                      'especie': mascota.especie,
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: Colors.white),
                  onPressed: () => context.goNamed(
                    'mascota-editar',
                    pathParameters: {'id': mascota.id},
                    extra: mascota,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.qr_code_2, color: Colors.white),
                  onPressed: () => _mostrarQR(context, mascota),
                ),
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf_outlined, color: Colors.white),
                  tooltip: 'Exportar Historial PDF',
                  onPressed: () async {
                    final historial = ref.read(historialMedicoProvider(mascota.id)).asData?.value ?? [];
                    
                    await PdfExportService.exportarHistorialMedico(
                      mascota: mascota,
                      historial: historial,
                      ownerName: 'Propietario de ${mascota.nombre}',
                    );
                  },
                ),
              ],
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarDelegate(
                TabBar(
                  tabs: const [
                    Tab(text: 'Actividades'),
                    Tab(text: 'Historial Médico'),
                    Tab(text: 'Estadísticas'),
                  ],
                  labelColor: AppTheme.primaryColor,
                  indicatorColor: AppTheme.primaryColor,
                  dividerColor: isDark ? AppTheme.darkSurface : Colors.grey.shade200,
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _ActividadesTab(mascotaId: mascota.id),
              _HistorialTab(mascotaId: mascota.id, mascotaNombre: mascota.nombre),
              _EstadisticasTab(mascotaId: mascota.id),
            ],
          ),
        ),
      ),
    );
  }

  void _mostrarQR(BuildContext context, MascotaModel mascota) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _QRBottomSheet(mascota: mascota),
    );
  }
}

class _ActividadesTab extends ConsumerStatefulWidget {
  final String mascotaId;
  const _ActividadesTab({required this.mascotaId});

  @override
  ConsumerState<_ActividadesTab> createState() => _ActividadesTabState();
}

class _ActividadesTabState extends ConsumerState<_ActividadesTab> {
  
  final Set<String> _pendientes = {};

  static const _tiposActividad = [
    ('comida_manana', '🌅', 'Desayuno'),
    ('comida_tarde',  '🍽️', 'Almuerzo'),
    ('comida_noche',  '🌙', 'Cena'),
    ('paseo',         '🦮', 'Paseo'),
    ('medicacion',    '💊', 'Medicación'),
    ('agua',          '💧', 'Agua'),
    ('higiene',       '🛁', 'Higiene'),
    ('juego',         '🎾', 'Juego'),
  ];

  @override
  Widget build(BuildContext context) {
    final actividadesStream = ref.watch(actividadesHoyProvider(widget.mascotaId));

    return actividadesStream.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (actividades) {
        final registradas = actividades.map((a) => a.tipoActividad).toSet();
        
        _pendientes.removeAll(registradas);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Hoy, ${DateFormat('d \'de\' MMMM', 'es').format(DateTime.now())}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: _tiposActividad.map((tipo) {
                final yaHecho = registradas.contains(tipo.$1) || _pendientes.contains(tipo.$1);
                return _ActividadButton(
                  emoji: tipo.$2,
                  label: tipo.$3,
                  hecho: yaHecho,
                  onTap: yaHecho ? null : () async {
                    setState(() => _pendientes.add(tipo.$1));
                    try {
                      await ref.read(actividadesNotifierProvider.notifier)
                          .registrarActividad(mascotaId: widget.mascotaId, tipoActividad: tipo.$1);
                    } catch (e) {
                      debugPrint('Error registrando actividad: \$e');
                      if (context.mounted) setState(() => _pendientes.remove(tipo.$1));
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            if (actividades.isNotEmpty) ...[
              const Text(
                'Registro del día',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 12),
              ...actividades.map((a) => _ActividadTile(actividad: a)),
            ],
          ],
        );
      },
    );
  }
}

class _ActividadButton extends StatelessWidget {
  final String emoji;
  final String label;
  final bool hecho;
  final VoidCallback? onTap;

  const _ActividadButton({
    required this.emoji,
    required this.label,
    required this.hecho,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: hecho
              ? AppTheme.accentColor.withValues(alpha: 0.2)
              : AppTheme.primaryColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hecho ? AppTheme.accentColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(hecho ? '✅' : emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: hecho ? AppTheme.accentColor : AppTheme.primaryColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActividadTile extends StatelessWidget {
  final ActividadModel actividad;
  const _ActividadTile({required this.actividad});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Text(actividad.tipoEnum.emoji, style: const TextStyle(fontSize: 28)),
      title: Text(actividad.tipoEnum.label),
      subtitle: Text(
        DateFormat('HH:mm').format(actividad.timestamp.toLocal()),
        style: const TextStyle(fontSize: 12),
      ),
      trailing: const Icon(Icons.check_circle, color: AppTheme.accentColor),
    );
  }
}

class _HistorialTab extends ConsumerWidget {
  final String mascotaId;
  final String mascotaNombre;
  const _HistorialTab({
    required this.mascotaId,
    required this.mascotaNombre,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historialAsync = ref.watch(historialMedicoProvider(mascotaId));

    return historialAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (historial) {
        return Stack(
          children: [
            historial.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('💊', style: TextStyle(fontSize: 48)),
                        SizedBox(height: 16),
                        Text('Sin registros médicos aún.',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        SizedBox(height: 8),
                        Text('Toca el botón + para agregar.',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                    itemCount: historial.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return _HistorialCard(item: historial[index]);
                    },
                  ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.extended(
                onPressed: () => context.goNamed(
                  'historial-nuevo',
                  pathParameters: {'id': mascotaId},
                  queryParameters: {'nombre': mascotaNombre},
                ),
                icon: const Icon(Icons.add),
                label: const Text('Nuevo registro'),
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HistorialCard extends StatelessWidget {
  final HistorialModel item;
  const _HistorialCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tieneAlerta = item.tieneAlertaPendiente;
    final dias = item.diasRestantes;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: tieneAlerta && dias != null && dias <= 7
            ? Border.all(color: AppTheme.warningColor, width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(item.tipoEnum.emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  DateFormat('d MMM yyyy', 'es').format(item.fechaEvento),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                if (tieneAlerta && dias != null)
                  Text(
                    '⏰ Próxima dosis en $dias días',
                    style: TextStyle(
                      fontSize: 12,
                      color: dias <= 7 ? AppTheme.warningColor : AppTheme.accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          Text(item.veterinario ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}

class _EstadisticasTab extends ConsumerWidget {
  final String mascotaId;
  const _EstadisticasTab({required this.mascotaId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pesosAsync = ref.watch(historialPesosProvider(mascotaId));

    return pesosAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (pesos) {
        if (pesos.length < 2) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('⚖️', style: TextStyle(fontSize: 48)),
                SizedBox(height: 16),
                Text('Agrega al menos 2 registros\nde peso para ver la curva.',
                    textAlign: TextAlign.center),
              ],
            ),
          );
        }

        final spots = pesos.asMap().entries.map((e) {
          return FlSpot(e.key.toDouble(), (e.value.pesoKg ?? 0));
        }).toList();

        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Curva de Peso',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 24),
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: AppTheme.primaryColor,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        ),
                      ),
                    ],
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: const FlTitlesData(
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QRBottomSheet extends StatelessWidget {
  final MascotaModel mascota;
  const _QRBottomSheet({required this.mascota});

  @override
  Widget build(BuildContext context) {
    final url = 'petmanager://carne/${mascota.qrSlug}';
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Carné de ${mascota.nombre}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
          ),
          const SizedBox(height: 8),
          const Text(
            'Escanea este QR para ver el perfil público\ny datos de emergencia.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          QrImageView(
            data: url,
            version: QrVersions.auto,
            size: 200,
          ),
          const SizedBox(height: 16),
          Text(url, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              final link = 'petmanager://carne/${mascota.qrSlug}';
              Share.share(
                '¡Hola! Te comparto el carné digital de mi mascota ${mascota.nombre} 🐾\n\n'
                'Puedes ver su información médica aquí:\n$link',
                subject: 'Carné Digital de ${mascota.nombre}',
              );
            },
            icon: const Icon(Icons.share),
            label: const Text('Compartir carné'),
          ),
        ],
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _TabBarDelegate(this.tabBar);

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override double get maxExtent => tabBar.preferredSize.height;
  @override double get minExtent => tabBar.preferredSize.height;
  @override bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => false;
}
