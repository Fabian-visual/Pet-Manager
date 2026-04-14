import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_theme.dart';

final onboardingCompletadoProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('onboarding_completado') ?? false;
});

class _OnboardingSlide {
  final String emoji;
  final String titulo;
  final String descripcion;
  final Color color;
  final Color colorClaro;

  const _OnboardingSlide({
    required this.emoji,
    required this.titulo,
    required this.descripcion,
    required this.color,
    required this.colorClaro,
  });
}

const _slides = [
  _OnboardingSlide(
    emoji: '🐾',
    titulo: 'Tu mascota,\nsiempre contigo',
    descripcion:
        'Pet Manager es el diario inteligente de tu mascota. Registra su historia, cuida su salud y nunca olvides una cita importante.',
    color: AppTheme.primaryColor,
    colorClaro: Color(0xFFEDE7F6),
  ),
  _OnboardingSlide(
    emoji: '💊',
    titulo: 'Olvídate de\nolvidar',
    descripcion:
        'Agenda vacunas, medicamentos y consultas. Recibirás alertas inteligentes antes de que venza cualquier dosis o cita.',
    color: Color(0xFF43B89C),
    colorClaro: Color(0xFFE0F5EF),
  ),
  _OnboardingSlide(
    emoji: '👨‍👩‍👧‍👦',
    titulo: 'Cuiden juntos\nen familia',
    descripcion:
        'Invita a tu pareja o hijos. Todos verán el registro de actividades en tiempo real — quién dio de comer, quién sacó a pasear.',
    color: Color(0xFFFF6B6B),
    colorClaro: Color(0xFFFFEDED),
  ),
  _OnboardingSlide(
    emoji: '🤖',
    titulo: 'VetBot,\ntu asistente IA',
    descripcion:
        'Pregúntale cualquier cosa sobre la salud de tu mascota. Responde con el historial real de tu mascota para darte consejos personalizados.',
    color: Color(0xFF6C63FF),
    colorClaro: Color(0xFFEEEDFF),
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _paginaActual = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _completar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completado', true);
    if (mounted) context.go('/login');
  }

  void _siguiente() {
    if (_paginaActual < _slides.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _completar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_paginaActual];
    final esUltimo = _paginaActual == _slides.length - 1;

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              slide.colorClaro,
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextButton(
                    onPressed: _completar,
                    child: Text(
                      'Omitir',
                      style:
                          TextStyle(color: slide.color.withValues(alpha: 0.6)),
                    ),
                  ),
                ),
              ),

              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  onPageChanged: (i) => setState(() => _paginaActual = i),
                  itemCount: _slides.length,
                  itemBuilder: (_, i) => _SlideWidget(slide: _slides[i]),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _slides.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _paginaActual ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _paginaActual
                            ? slide.color
                            : slide.color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        child: ElevatedButton(
                          onPressed: _siguiente,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: slide.color,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            elevation: 4,
                            shadowColor: slide.color.withValues(alpha: 0.4),
                          ),
                          child: Text(
                            esUltimo ? '¡Comenzar!' : 'Siguiente',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (esUltimo) ...[
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => context.go('/login'),
                        child: Text(
                          '¿Ya tienes cuenta? Inicia sesión',
                          style: TextStyle(
                              color: slide.color.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideWidget extends StatelessWidget {
  final _OnboardingSlide slide;
  const _SlideWidget({required this.slide});

  @override
  Widget build(BuildContext context) {
    
    return LayoutBuilder(
      builder: (context, constraints) {
        
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  
                  Container(
                    width: 160, 
                    height: 160,
                    decoration: BoxDecoration(
                      color: slide.color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        slide.emoji,
                        style: const TextStyle(fontSize: 80),
                      )
                          .animate(key: ValueKey(slide.emoji))
                          .scale(
                            begin: const Offset(0.5, 0.5),
                            duration: 500.ms,
                            curve: Curves.elasticOut,
                          )
                          .fadeIn(),
                    ),
                  ),
                  const SizedBox(height: 32), 

                  Text(
                    slide.titulo,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                      color: slide.color,
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate(key: ValueKey('${slide.titulo}_t'))
                      .fadeIn(delay: 200.ms)
                      .slideY(begin: 0.2),
                  const SizedBox(height: 20),

                  Text(
                    slide.descripcion,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black87.withValues(alpha: 0.65),
                      height: 1.5, 
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate(key: ValueKey('${slide.titulo}_d'))
                      .fadeIn(delay: 350.ms)
                      .slideY(begin: 0.2),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
