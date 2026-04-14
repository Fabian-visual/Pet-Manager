import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_theme.dart';

class ChatMessage {
  final String texto;
  final bool esUsuario;
  final DateTime timestamp;

  const ChatMessage({
    required this.texto,
    required this.esUsuario,
    required this.timestamp,
  });
}

class ChatIaNotifier extends StateNotifier<List<ChatMessage>> {
  ChatIaNotifier() : super([]);

  Future<void> enviarMensaje({
    required String mensaje,
    required String mascotaId,
  }) async {
    
    state = [
      ...state,
      ChatMessage(texto: mensaje, esUsuario: true, timestamp: DateTime.now()),
    ];

    final systemPrompt = await _buildSystemPrompt(mascotaId);

    final historialChat = state
        .where((m) => !(m.esUsuario && m.texto == mensaje))
        .take(10)
        .map((m) => {
              'role': m.esUsuario ? 'user' : 'model',
              'parts': [
                {'text': m.texto}
              ],
            })
        .toList();

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'chat-ia',
        body: {
          'system': systemPrompt,
          'mensaje': mensaje,
          'historial': historialChat,
        },
      );

      if (response.status != 200) {
        throw Exception('Error ${response.status}: ${response.data}');
      }

      final respuesta = response.data['respuesta'] as String? ??
          'No pude procesar tu pregunta. Intenta de nuevo.';

      state = [
        ...state,
        ChatMessage(
            texto: respuesta, esUsuario: false, timestamp: DateTime.now()),
      ];
    } catch (e) {
      state = [
        ...state,
        ChatMessage(
          texto: '⚠️ $e',
          esUsuario: false,
          timestamp: DateTime.now(),
        ),
      ];
    }
  }

  void limpiarChat() => state = [];

  Future<String> _buildSystemPrompt(String mascotaId) async {
    try {
      final mascota = await Supabase.instance.client
          .from('mis_mascotas')
          .select()
          .eq('id', mascotaId)
          .single();

      final historial = await Supabase.instance.client
          .from('historial_medico')
          .select()
          .eq('mascota_id', mascotaId)
          .order('fecha_evento', ascending: false)
          .limit(20);

      final alergias = (historial as List)
          .where((h) => h['tipo_registro'] == 'alergia')
          .map((h) {
            final extra = h['datos_extra'] as Map<String, dynamic>? ?? {};
            return extra['alergia_a'] as String? ?? '';
          })
          .where((s) => s.isNotEmpty)
          .join(', ');

      final vacunas = historial
          .where((h) => h['tipo_registro'] == 'vacuna')
          .take(3)
          .map((h) => '${h['titulo']} (${h['fecha_evento']})')
          .join(', ');

      final pesoReciente = historial
          .cast<Map<String, dynamic>>()
          .where((h) => h['tipo_registro'] == 'peso')
          .firstOrNull;
      final pesoStr = pesoReciente != null
          ? '${(pesoReciente['datos_extra'] as Map)['peso_kg']} kg'
          : 'no registrado';

      String edadStr = 'no registrada';
      if (mascota['fecha_nacimiento'] != null) {
        final nacimiento = DateTime.parse(mascota['fecha_nacimiento'] as String);
        final meses = DateTime.now().difference(nacimiento).inDays ~/ 30;
        edadStr = meses < 12 ? '$meses meses' : '${meses ~/ 12} años';
      }

      return '''
Eres un asistente veterinario virtual amigable y experto llamado "VetBot 🐾".
Respondes SIEMPRE en español. Eres empático, claro y accesible para dueños de mascotas.

DATOS DE LA MASCOTA:
- Nombre: ${mascota['nombre']}
- Especie: ${mascota['especie']}
- Raza: ${mascota['raza'] ?? 'no especificada'}
- Edad: $edadStr
- Sexo: ${mascota['sexo'] ?? 'no especificado'}
- Peso actual: $pesoStr
- Alergias conocidas: ${alergias.isEmpty ? 'ninguna registrada' : alergias}
- Últimas vacunas: ${vacunas.isEmpty ? 'sin registro' : vacunas}

INSTRUCCIONES:
1. Personaliza SIEMPRE usando el nombre y datos de la mascota.
2. Síntomas graves (convulsiones, dificultad respiratoria, sangrado) → recomienda veterinario URGENTE.
3. No diagnostiques enfermedades. Da orientación general y señales de alarma.
4. Para alimentación, considera la especie y posibles alergias.
5. Responde en máximo 3-4 párrafos cortos.
6. Usa emojis con moderación para ser amigable.
''';
    } catch (_) {
      return '''
Eres un asistente veterinario virtual llamado "VetBot 🐾".
Responde siempre en español, de forma clara y empática.
Ante síntomas graves, siempre recomienda consultar al veterinario.
''';
    }
  }
}

final chatIaNotifierProvider =
    StateNotifierProvider<ChatIaNotifier, List<ChatMessage>>(
  (ref) => ChatIaNotifier(),
);

class ChatIaScreen extends ConsumerStatefulWidget {
  final String mascotaId;
  final String mascotaNombre;
  final String mascotaEspecie;

  const ChatIaScreen({
    required this.mascotaId,
    required this.mascotaNombre,
    required this.mascotaEspecie,
    super.key,
  });

  @override
  ConsumerState<ChatIaScreen> createState() => _ChatIaScreenState();
}

class _ChatIaScreenState extends ConsumerState<ChatIaScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _enviando = false;

  List<String> get _preguntasSugeridas {
    final base = [
      '¿Cuántas veces al día debe comer ${widget.mascotaNombre}?',
      '¿Cuáles son los síntomas de estrés?',
      '¿Con qué frecuencia debe bañarse?',
    ];
    if (widget.mascotaEspecie == 'perro') {
      return [...base, '¿Puede comer manzana?', '¿Cuánto ejercicio necesita?'];
    } else if (widget.mascotaEspecie == 'gato') {
      return [
        ...base,
        '¿Por qué frota la cabeza contra todo?',
        '¿Cuántas horas es normal que duerma?',
      ];
    }
    return base;
  }

  Future<void> _enviar([String? textoForzado]) async {
    final texto = textoForzado ?? _inputCtrl.text.trim();
    if (texto.isEmpty || _enviando) return;

    _inputCtrl.clear();
    setState(() => _enviando = true);

    await ref.read(chatIaNotifierProvider.notifier).enviarMensaje(
          mensaje: texto,
          mascotaId: widget.mascotaId,
        );

    setState(() => _enviando = false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mensajes = ref.watch(chatIaNotifierProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('VetBot 🐾'),
            Text(
              'Asistente de ${widget.mascotaNombre}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          if (mensajes.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Limpiar chat',
              onPressed: () =>
                  ref.read(chatIaNotifierProvider.notifier).limpiarChat(),
            ),
        ],
      ),
      body: Column(
        children: [
          
          Expanded(
            child: mensajes.isEmpty
                ? _EmptyChat(
                    mascotaNombre: widget.mascotaNombre,
                    sugerencias: _preguntasSugeridas,
                    onSugerencia: (s) => _enviar(s),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: mensajes.length + (_enviando ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == mensajes.length && _enviando) {
                        return const _TypingIndicator();
                      }
                      return _BurbujaMensaje(mensaje: mensajes[i]);
                    },
                  ),
          ),

          if (mensajes.isNotEmpty && !_enviando)
            _SugerenciasRapidas(
              sugerencias: _preguntasSugeridas.take(2).toList(),
              onTap: (s) => _enviar(s),
            ),

          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark ? AppTheme.darkCard : Colors.grey.shade200,
                ),
              ),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      decoration: InputDecoration(
                        hintText:
                            'Pregunta sobre ${widget.mascotaNombre}...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _enviar(),
                      maxLines: 3,
                      minLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton.small(
                    onPressed: _enviando ? null : () => _enviar(),
                    backgroundColor: AppTheme.primaryColor,
                    child: _enviando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send, color: Colors.white, size: 18),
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

class _BurbujaMensaje extends StatelessWidget {
  final ChatMessage mensaje;
  const _BurbujaMensaje({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    final esUsuario = mensaje.esUsuario;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Animate(
      effects: [
        FadeEffect(duration: 200.ms),
        SlideEffect(
          begin: Offset(esUsuario ? 0.1 : -0.1, 0),
          duration: 200.ms,
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment:
              esUsuario ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!esUsuario) ...[
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('🐾', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: esUsuario
                      ? AppTheme.primaryColor
                      : isDark
                          ? AppTheme.darkCard
                          : Colors.grey.shade100,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(esUsuario ? 18 : 4),
                    bottomRight: Radius.circular(esUsuario ? 4 : 18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  mensaje.texto,
                  style: TextStyle(
                    color: esUsuario ? Colors.white : null,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
              ),
            ),
            if (esUsuario) const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppTheme.primaryColor,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('🐾', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkCard
                  : Colors.grey.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final delay = i * 0.3;
                    final offset = (_ctrl.value + delay) % 1.0;
                    final y = offset < 0.5
                        ? -4.0 * (offset / 0.5)
                        : -4.0 * (1.0 - (offset - 0.5) / 0.5);
                    return Transform.translate(
                      offset: Offset(0, y),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  final String mascotaNombre;
  final List<String> sugerencias;
  final ValueChanged<String> onSugerencia;

  const _EmptyChat({
    required this.mascotaNombre,
    required this.sugerencias,
    required this.onSugerencia,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 32),
          const Text('🐾', style: TextStyle(fontSize: 64))
              .animate()
              .scale(duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(height: 16),
          Text(
            '¡Hola! Soy VetBot',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Pregúntame cualquier cosa sobre $mascotaNombre.\nTengo su perfil completo para darte respuestas personalizadas.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, height: 1.6),
          ),
          const SizedBox(height: 32),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Preguntas sugeridas:',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
          ...sugerencias.map(
            (s) => _SugerenciaChip(texto: s, onTap: () => onSugerencia(s)),
          ),
        ],
      ),
    );
  }
}

class _SugerenciasRapidas extends StatelessWidget {
  final List<String> sugerencias;
  final ValueChanged<String> onTap;

  const _SugerenciasRapidas(
      {required this.sugerencias, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: sugerencias
            .map((s) => _SugerenciaChip(texto: s, onTap: () => onTap(s)))
            .toList(),
      ),
    );
  }
}

class _SugerenciaChip extends StatelessWidget {
  final String texto;
  final VoidCallback onTap;

  const _SugerenciaChip({required this.texto, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8, right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          border:
              Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(16),
          color: AppTheme.primaryColor.withValues(alpha: 0.06),
        ),
        child: Text(
          texto,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
