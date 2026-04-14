import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_theme.dart';

class ScannerQrScreen extends StatefulWidget {
  const ScannerQrScreen({super.key});

  @override
  State<ScannerQrScreen> createState() => _ScannerQrScreenState();
}

class _ScannerQrScreenState extends State<ScannerQrScreen>
    with SingleTickerProviderStateMixin {
  MobileScannerController? _controller;
  bool _processed = false;
  late AnimationController _lineCtrl;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
    _lineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller?.dispose();
    _lineCtrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_processed) return;
    final barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final raw = barcode.rawValue;
      if (raw == null) continue;
      _processed = true;
      _handleUrl(raw);
      break;
    }
  }

  void _handleUrl(String url) {
    
    final uri = Uri.tryParse(url);
    if (uri == null) {
      _mostrarError('QR no reconocido');
      return;
    }

    if (uri.pathSegments.length >= 2 && uri.pathSegments[0] == 'carne') {
      final slug = uri.pathSegments[1];
      context.go('/carne/$slug');
      return;
    }

    if (uri.pathSegments.length >= 2 &&
        uri.pathSegments[0] == 'invitacion') {
      final token = uri.pathSegments[1];
      context.go('/invitacion/$token');
      return;
    }

    _mostrarResultadoExterno(url);
  }

  void _mostrarError(String msg) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('QR no válido'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _processed = false);
            },
            child: const Text('Volver a escanear'),
          ),
        ],
      ),
    );
  }

  void _mostrarResultadoExterno(String url) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('QR externo detectado'),
        content: Text(url),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _processed = false);
            },
            child: const Text('Escanear otro'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _toggleTorch() => _controller?.toggleTorch();
  void _switchCamera() => _controller?.switchCamera();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          
          MobileScanner(
            controller: _controller!,
            onDetect: _onDetect,
          ),

          CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _OverlayPainter(),
          ),

          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                children: [
                  
                  ..._buildCorners(),
                  
                  AnimatedBuilder(
                    animation: _lineCtrl,
                    builder: (_, __) => Positioned(
                      top: _lineCtrl.value * 240,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              AppTheme.primaryColor,
                              Colors.transparent,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryColor.withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back,
                            color: Colors.white),
                        onPressed: () => context.pop(),
                      ),
                      const Expanded(
                        child: Text(
                          'Escanear QR',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      
                      ValueListenableBuilder<MobileScannerState>(
                        valueListenable: _controller!,
                        builder: (context, state, child) {
                          final on = state.torchState == TorchState.on;
                          return IconButton(
                            icon: Icon(
                              on ? Icons.flash_on : Icons.flash_off,
                              color: on ? Colors.yellow : Colors.white70,
                            ),
                            onPressed: _toggleTorch,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent],
                ),
              ),
              child: Column(
                children: [
                  const Text(
                    'Apunta al código QR de la\ntarjeta de tu mascota',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _BotonAccion(
                        icon: Icons.flip_camera_ios,
                        label: 'Cambiar cámara',
                        onTap: _switchCamera,
                      ),
                      const SizedBox(width: 16),
                      _BotonAccion(
                        icon: Icons.image_outlined,
                        label: 'Desde galería',
                        onTap: _escanearDesdeGaleria,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _escanearDesdeGaleria() async {
    
  }

  List<Widget> _buildCorners() {
    const size = 28.0;
    const thick = 3.0;
    const color = AppTheme.primaryColor;
    return [
      
      Positioned(
          top: 0,
          left: 0,
          child: Container(
              width: size,
              height: thick,
              color: color)),
      Positioned(
          top: 0,
          left: 0,
          child: Container(
              width: thick,
              height: size,
              color: color)),
      
      Positioned(
          top: 0,
          right: 0,
          child: Container(
              width: size,
              height: thick,
              color: color)),
      Positioned(
          top: 0,
          right: 0,
          child: Container(
              width: thick,
              height: size,
              color: color)),
      
      Positioned(
          bottom: 0,
          left: 0,
          child: Container(
              width: size,
              height: thick,
              color: color)),
      Positioned(
          bottom: 0,
          left: 0,
          child: Container(
              width: thick,
              height: size,
              color: color)),
      
      Positioned(
          bottom: 0,
          right: 0,
          child: Container(
              width: size,
              height: thick,
              color: color)),
      Positioned(
          bottom: 0,
          right: 0,
          child: Container(
              width: thick,
              height: size,
              color: color)),
    ];
  }
}

class _OverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.65);
    const scanSize = 260.0;
    final left = (size.width - scanSize) / 2;
    final top = (size.height - scanSize) / 2;
    final scanRect = Rect.fromLTWH(left, top, scanSize, scanSize);
    final fullRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final path = Path()
      ..addRect(fullRect)
      ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(12)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BotonAccion extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _BotonAccion({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
                color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
