import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart' show ImagePicker, ImageSource;
import 'analyzing_screen.dart';

class FaceScanScreen extends StatefulWidget {
  /// Usia yang diisi pengguna tepat sebelum scan.
  final int? age;
  FaceScanScreen({super.key, this.age});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  CameraController? _controller;
  List<CameraDescription>? cameras;
  bool _isCameraInitialized = false;
  bool _capturing = false;
  int _timer = 0; // 0 = mati, 3 atau 10 detik
  int _countdown = 0;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      cameras = await availableCameras();
      if (cameras != null && cameras!.isNotEmpty) {
        final frontCamera = cameras!.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
          orElse: () => cameras!.first,
        );

        _controller = CameraController(
          frontCamera,
          ResolutionPreset.high,
          enableAudio: false,
        );

        await _controller!.initialize();
        if (!mounted) return;
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    if (_capturing) return;
    setState(() => _timer = _timer == 0 ? 3 : (_timer == 3 ? 10 : 0));
  }

  Future<void> _pickFromGallery() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      // Diperkecil supaya tidak melewati batas ukuran unggah
      final file = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 1600, imageQuality: 90);
      if (file != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                AnalyzingScreen(age: widget.age, imagePath: file.path),
          ),
        );
        return;
      }
    } catch (e) {
      debugPrint('Gagal membuka galeri: $e');
    }
    if (mounted) setState(() => _capturing = false);
  }

  Future<void> _capture() async {
    if (_capturing) return;
    setState(() => _capturing = true);

    for (var i = _timer; i > 0; i--) {
      setState(() => _countdown = i);
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
    }
    setState(() => _countdown = 0);

    String? path;
    try {
      if (_isCameraInitialized && _controller != null) {
        final XFile file = await _controller!.takePicture();
        path = file.path;
      }
    } catch (e) {
      debugPrint('Gagal mengambil foto: $e');
    }

    if (!mounted) return;
    setState(() => _capturing = false);
    if (path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto gagal diambil, coba lagi')),
      );
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AnalyzingScreen(age: widget.age, imagePath: path!),
      ),
    );
  }

  Widget _buildCamera() {
    final c = _controller!;
    final landscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final ratio = landscape ? c.value.aspectRatio : 1 / c.value.aspectRatio;
    return ClipRect(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: 300,
            height: 300 / ratio,
            child: CameraPreview(c),
          ),
        ),
      ),
    );
  }

  Widget _statusChip(IconData icon, String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Color(0xFFFFD3C6)),
          SizedBox(width: 6),
          Text(text, style: TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF131F1A),
      body: Stack(
        children: [
          _isCameraInitialized && _controller != null
              ? _buildCamera()
              : Center(
                  child: CircularProgressIndicator(color: Color(0xFFFFD3C6)),
                ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Scan wajah',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('Tutup',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _statusChip(Icons.check, 'Cahaya cukup'),
                          _statusChip(Icons.check, 'Wajah terdeteksi'),
                          if (widget.age != null)
                            _statusChip(
                                Icons.cake_outlined, 'Usia ${widget.age} th'),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: CustomPaint(
                          painter: DashedOvalPainter(),
                          child: SizedBox(width: 240, height: 320),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(bottom: 24, left: 24, right: 24),
                  child: Column(
                    children: [
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Posisikan wajah di dalam oval dan tahan sebentar',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _sideButton(
                            const Icon(Icons.image_outlined,
                                color: Colors.white, size: 20),
                            _pickFromGallery,
                          ),
                          GestureDetector(
                            onTap: _capture,
                            child: Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 3),
                              ),
                              child: Container(
                                margin: EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Color(0xFFFFD3C6),
                                  shape: BoxShape.circle,
                                ),
                                child: _capturing
                                    ? Padding(
                                        padding: EdgeInsets.all(22),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 3,
                                          color: Colors.black87,
                                        ),
                                      )
                                    : Icon(Icons.camera,
                                        color: Colors.black87, size: 32),
                              ),
                            ),
                          ),
                          _sideButton(
                            _timer == 0
                                ? const Icon(Icons.timer_outlined,
                                    color: Colors.white, size: 20)
                                : Text(
                                    '${_countdown > 0 ? _countdown : _timer}s',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold),
                                  ),
                            _toggleTimer,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideButton(Widget icon, VoidCallback onPressed) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white54, width: 1.5),
      ),
      child: IconButton(
        icon: icon,
        onPressed: onPressed,
      ),
    );
  }
}

class DashedOvalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color(0xFFFFD3C6)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final ovalPath = Path()..addOval(Rect.fromLTWH(0, 0, size.width, size.height));

    final dashPath = Path();
    const dashWidth = 8.0;
    const dashSpace = 6.0;

    for (final ui.PathMetric metric in ovalPath.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        dashPath.addPath(
          metric.extractPath(distance, distance + dashWidth),
          Offset.zero,
        );
        distance += dashWidth + dashSpace;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}