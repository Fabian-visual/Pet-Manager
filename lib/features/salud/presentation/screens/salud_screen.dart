import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:intl/intl.dart';

import '../../../mascotas/presentation/providers/mascotas_provider.dart';
import '../../../mascotas/data/models/historial_model.dart';
import '../../../../core/theme/app_theme.dart';

class SaludScreen extends ConsumerWidget {
  const SaludScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertasAsync = ref.watch(alertasSaludProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendario de Salud')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(alertasSaludProvider.future),
        child: CustomScrollView(
          slivers: [

            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: alertasAsync.when(
                loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator())),
                error: (e, _) => SliverFillRemaining(child: Center(child: Text('Error: $e'))),
                data: (alertas) {
                  if (alertas.isEmpty) {
                    return const SliverFillRemaining(
                      child: _EmptySaludState(),
                    );
                  }
                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final alerta = alertas[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _AlertaSaludCard(alerta: alerta),
                        );
                      },
                      childCount: alertas.length,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertaSaludCard extends StatelessWidget {
  final HistorialModel alerta;
  const _AlertaSaludCard({required this.alerta});

  @override
  Widget build(BuildContext context) {
    final dias = alerta.diasRestantes ?? 0;
    final mascotaNombre = alerta.mascotaNombre ?? 'Tu mascota';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: dias <= 3
            ? Border.all(color: Colors.red.shade300, width: 1.5)
            : dias <= 7
                ? Border.all(color: AppTheme.warningColor, width: 1.5)
                : null,
      ),
      child: Row(
        children: [
          Text(alerta.tipoEnum.emoji, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(alerta.titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '$mascotaNombre · ${alerta.tipoEnum.label}',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                DateFormat('d MMM', 'es').format(alerta.proximaFecha!),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                'en $dias días',
                style: TextStyle(
                  fontSize: 12,
                  color: dias <= 3
                      ? Colors.red
                      : dias <= 7
                          ? AppTheme.warningColor
                          : AppTheme.accentColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptySaludState extends StatelessWidget {
  const _EmptySaludState();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('🗓️', style: TextStyle(fontSize: 64)),
        SizedBox(height: 16),
        Text('¡Todo al día! Sin alertas próximas.', style: TextStyle(fontWeight: FontWeight.w700)),
        SizedBox(height: 8),
        Text(
          'Las vacunas y medicamentos de tus\nmascotas aparecerán aquí.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }
}
