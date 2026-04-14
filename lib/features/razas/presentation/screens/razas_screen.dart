import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/supabase_keys.dart';

class RazaResumen {
  final String id;
  final String nombre;
  final String? imagenUrl;
  final String especie; 

  const RazaResumen({
    required this.id,
    required this.nombre,
    this.imagenUrl,
    required this.especie,
  });
}

final filtroEspecieProvider = StateProvider<String>((ref) => 'perro');
final busquedaRazaProvider = StateProvider<String>((ref) => '');

final razasProvider = FutureProvider.family<List<RazaResumen>, String>(
  (ref, especie) async {
    final url = especie == 'perro'
        ? 'https://api.thedogapi.com/v1/breeds?limit=200&attach_breed=1'
        : 'https://api.thecatapi.com/v1/breeds?limit=200';
    final apiKey = especie == 'perro'
        ? SupabaseKeys.dogApiKey
        : SupabaseKeys.catApiKey;

    final response = await http.get(
      Uri.parse(url),
      headers: {'x-api-key': apiKey},
    );
    final List data = jsonDecode(response.body);
    return data.map((raza) {
      String? imgUrl;
      if (raza['image'] != null) {
        imgUrl = raza['image']['url'] as String?;
      }
      
      if (imgUrl == null && raza['reference_image_id'] != null) {
        final imgId = raza['reference_image_id'] as String;
        imgUrl = especie == 'perro'
            ? 'https://cdn2.thedogapi.com/images/$imgId.jpg'
            : 'https://cdn2.thecatapi.com/images/$imgId.jpg';
      }
      return RazaResumen(
        id: raza['id'].toString(),
        nombre: raza['name'] as String,
        imagenUrl: imgUrl,
        especie: especie,
      );
    }).toList();
  },
);

class RazasScreen extends ConsumerWidget {
  const RazasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final especie = ref.watch(filtroEspecieProvider);
    final busqueda = ref.watch(busquedaRazaProvider);
    final razasAsync = ref.watch(razasProvider(especie));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Razas'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar raza...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => ref.read(busquedaRazaProvider.notifier).state = v,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'perro', label: Text('🐶 Perros'), icon: Icon(Icons.pets)),
                ButtonSegment(value: 'gato', label: Text('🐱 Gatos'), icon: Icon(Icons.catching_pokemon)),
              ],
              selected: {especie},
              onSelectionChanged: (s) =>
                  ref.read(filtroEspecieProvider.notifier).state = s.first,
            ),
          ),
          Expanded(
            child: razasAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (razas) {
                final filtradas = busqueda.isEmpty
                    ? razas
                    : razas.where((r) =>
                        r.nombre.toLowerCase().contains(busqueda.toLowerCase())).toList();

                if (filtradas.isEmpty) {
                  return const Center(child: Text('Sin resultados para tu búsqueda.'));
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: filtradas.length,
                  itemBuilder: (context, i) => _RazaCard(raza: filtradas[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RazaCard extends StatelessWidget {
  final RazaResumen raza;
  const _RazaCard({required this.raza});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.goNamed(
        'raza-detalle',
        pathParameters: {'especie': raza.especie, 'razaId': raza.id},
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: raza.imagenUrl != null
                    ? Image.network(raza.imagenUrl!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(raza.especie))
                    : _placeholder(raza.especie),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                raza.nombre,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(String especie) {
    return Container(
      color: AppTheme.primaryColor.withValues(alpha: 0.1),
      child: Center(
        child: Text(especie == 'perro' ? '🐶' : '🐱',
            style: const TextStyle(fontSize: 48)),
      ),
    );
  }
}
