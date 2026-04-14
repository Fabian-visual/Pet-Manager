import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CarnePublicoScreen extends StatefulWidget {
  final String slug;
  const CarnePublicoScreen({required this.slug, super.key});

  @override
  State<CarnePublicoScreen> createState() => _CarnePublicoScreenState();
}

class _CarnePublicoScreenState extends State<CarnePublicoScreen> {
  Map<String, dynamic>? _mascota;
  List<String> _alergias = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    try {
      
      final mascota = await Supabase.instance.client
          .from('mis_mascotas')
          .select(
              'id, nombre, especie, raza, fecha_nacimiento, foto_url, contacto_emergencia, sexo')
          .eq('qr_slug', widget.slug)
          .single();

      final historialAlergias = await Supabase.instance.client
          .from('historial_medico')
          .select('datos_extra')
          .eq('mascota_id', mascota['id'] as String)
          .eq('tipo_registro', 'alergia');

      final alergias = (historialAlergias as List)
          .map((h) {
            final extra = h['datos_extra'] as Map<String, dynamic>? ?? {};
            return extra['alergia_a'] as String?;
          })
          .where((a) => a != null && a.isNotEmpty)
          .cast<String>()
          .toList();

      setState(() {
        _mascota = mascota;
        _alergias = alergias;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Carné no encontrado o no disponible.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null || _mascota == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🔍', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 16),
              Text(_error ?? 'Sin datos', textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    final mascota = _mascota!;
    final nombre = mascota['nombre'] ?? 'Mascota';
    final especie = mascota['especie'] ?? '';
    final raza = mascota['raza'];
    final fotoUrl = mascota['foto_url'];
    final contacto = mascota['contacto_emergencia'];

    return Scaffold(
      backgroundColor: const Color(0xFF0F0E1A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF4B44CC)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    const Text('🐾', style: TextStyle(fontSize: 32)),
                    const Text(
                      'PET MANAGER',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.white.withValues(alpha: 0.1),
                      backgroundImage:
                          fotoUrl != null ? NetworkImage(fotoUrl) : null,
                      child: fotoUrl == null
                          ? Text(
                              especie == 'perro'
                                  ? '🐶'
                                  : especie == 'gato'
                                      ? '🐱'
                                      : '🐾',
                              style: const TextStyle(fontSize: 56),
                            )
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (raza != null)
                      Text(
                        raza,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 15),
                      ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: QrImageView(
                        data:
                            'https://petmanager.app/carne/${widget.slug}',
                        version: QrVersions.auto,
                        size: 100,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              if (contacto != null && contacto.isNotEmpty)
                _InfoCard(
                  emoji: '📞',
                  titulo: 'Contacto de emergencia',
                  contenido: contacto,
                  urgente: true,
                ),

              const SizedBox(height: 12),

              if (_alergias.isNotEmpty)
                _InfoCard(
                  emoji: '⚠️',
                  titulo: 'Alergias conocidas',
                  contenido: _alergias.map((a) => '• $a').join('\n'),
                  urgente: true,
                ),

              const SizedBox(height: 32),
              Text(
                'Si encontraste esta mascota,\npor favor contáctanos 💙',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6), fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String emoji;
  final String titulo;
  final String contenido;
  final bool urgente;

  const _InfoCard({
    required this.emoji,
    required this.titulo,
    required this.contenido,
    this.urgente = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: urgente
            ? const Color(0xFFFF6584).withValues(alpha: 0.15)
            : const Color(0xFF1C1B2E),
        borderRadius: BorderRadius.circular(16),
        border: urgente
            ? Border.all(
                color: const Color(0xFFFF6584).withValues(alpha: 0.5))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                titulo,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            contenido,
            style: const TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
