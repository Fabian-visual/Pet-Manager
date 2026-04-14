import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';

final razaDetalleProvider = FutureProvider.family<Map<String, dynamic>, (String, String)>(
  (ref, params) async {
    final (especie, razaId) = params;

    final cached = await Supabase.instance.client
        .from('razas_cache')
        .select()
        .eq('id', razaId)
        .eq('especie', especie)
        .maybeSingle();

    if (cached != null && cached['traducido_en'] != null) {
      return cached;
    }

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'get-raza-traducida',
        body: {'razaId': razaId, 'especie': especie},
      );
      if (response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Respuesta vacía de la Edge Function');
    } catch (e) {
      debugPrint('⚠️ Error llamando a Edge Function: $e');
      
      return {
        'id': razaId,
        'especie': especie,
        'nombre_en': 'Raza desconocida (Requiere desplegar Edge Function)',
        'nombre_es': 'Raza desconocida (Error de Conexión)',
        'descripcion_es': 'No se pudo obtener el detalle traducido. Asegúrate de haber desplegado la Edge Function "get-raza-traducida" en tu proyecto de Supabase.',
        'data_original': {'name': 'Unknown Breed'},
      };
    }
  },
);

class RazaDetalleScreen extends ConsumerWidget {
  final String especie;
  final String razaId;

  const RazaDetalleScreen({
    required this.especie,
    required this.razaId,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final razaAsync = ref.watch(razaDetalleProvider((especie, razaId)));

    return razaAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (raza) => _RazaDetalleContent(raza: raza, especie: especie),
    );
  }
}

class _RazaDetalleContent extends StatelessWidget {
  final Map<String, dynamic> raza;
  final String especie;

  const _RazaDetalleContent({required this.raza, required this.especie});

  @override
  Widget build(BuildContext context) {
    final nombre = raza['nombre_es'] ?? raza['nombre_en'] ?? 'Sin nombre';
    final imagenUrl = raza['imagen_url'];
    final temperamento = raza['temperamento_es'] ?? 'No disponible';
    final descripcion = raza['descripcion_es'] ?? 'No disponible';
    final origen = raza['origen_es'] ?? raza['data_original']?['origin'] ?? '';
    final vidaMin = raza['data_original']?['life_span'] ?? '';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(nombre),
              background: imagenUrl != null
                  ? Image.network(imagenUrl, fit: BoxFit.cover)
                  : Container(
                      color: AppTheme.primaryColor.withValues(alpha: 0.15),
                      child: Center(
                        child: Text(especie == 'perro' ? '🐶' : '🐱',
                            style: const TextStyle(fontSize: 80)),
                      ),
                    ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (origen.isNotEmpty) _InfoChip(label: '📍 $origen'),
                    if (vidaMin.isNotEmpty) _InfoChip(label: '⏱️ $vidaMin'),
                    if (raza['peso_min_kg'] != null)
                      _InfoChip(label: '⚖️ ${raza['peso_min_kg']}-${raza['peso_max_kg']} kg'),
                  ],
                ),
                const SizedBox(height: 24),

                if (temperamento != 'No disponible') ...[
                  _SectionTitle('Temperamento'),
                  const SizedBox(height: 8),
                  Text(temperamento, style: const TextStyle(fontSize: 15, height: 1.6)),
                  const SizedBox(height: 20),
                ],

                if (descripcion != 'No disponible') ...[
                  _SectionTitle('Historia y descripción'),
                  const SizedBox(height: 8),
                  Text(descripcion, style: const TextStyle(fontSize: 15, height: 1.6)),
                  const SizedBox(height: 24),
                ],

                _AffiliadosSection(razaNombre: raza['nombre_en'] ?? nombre, especie: especie),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  const _InfoChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primaryColor)),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800));
  }
}

class _AffiliadosSection extends StatelessWidget {
  final String razaNombre;
  final String especie;

  const _AffiliadosSection({required this.razaNombre, required this.especie});

  @override
  Widget build(BuildContext context) {
    final query = Uri.encodeComponent('alimento para $razaNombre ${especie == "perro" ? "perro" : "gato"}');
    
    final amazonUrl = 'https://www.amazon.com/s?k=$query&tag=TU_AFFILIATE_TAG';
    
    final mlUrl = 'https://listado.mercadolibre.com.ve/$query';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Productos recomendados'),
        const SizedBox(height: 4),
        const Text('Alimentos y accesorios seleccionados para esta raza.',
            style: TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _AfiliateButton(
                label: 'Ver en Amazon',
                emoji: '🛒',
                color: const Color(0xFFFF9900),
                onTap: () => launchUrl(Uri.parse(amazonUrl), mode: LaunchMode.externalApplication),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _AfiliateButton(
                label: 'Ver en MercadoLibre',
                emoji: '🏪',
                color: const Color(0xFF3483FA),
                onTap: () => launchUrl(Uri.parse(mlUrl), mode: LaunchMode.externalApplication),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

class _AfiliateButton extends StatelessWidget {
  final String label;
  final String emoji;
  final Color color;
  final VoidCallback onTap;

  const _AfiliateButton({
    required this.label,
    required this.emoji,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
