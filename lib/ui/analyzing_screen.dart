import 'package:flutter/material.dart';
import 'api.dart';
import 'app_session.dart';
import 'skin_analysis_screen.dart';

/// Mengirim foto ke backend, menyimpan hasil, lalu membuka layar analisis.
class AnalyzingScreen extends StatefulWidget {
  final String imagePath;
  final int? age;
  const AnalyzingScreen({super.key, required this.imagePath, this.age});

  @override
  State<AnalyzingScreen> createState() => _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<AnalyzingScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _analyze();
  }

  Future<void> _analyze() async {
    setState(() => _error = null);
    try {
      final data = await Api.scan(widget.imagePath, widget.age);
      final record = AppSession.instance.addScan(
        skinType: data['skinType'] as String,
        problems: List<String>.from(data['problems'] as List),
        age: widget.age,
        imagePath: widget.imagePath,
      );
      if (!mounted) return;
      if (data['analyzer'] == 'mock') {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Ini hasil contoh: model belum tersambung.')));
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SkinAnalysisScreen(record: record)),
      );
    } catch (e) {
      debugPrint('Analisis gagal: $e');
      if (mounted) setState(() => _error =
          e is ApiException ? e.message : 'Analisis gagal. Periksa koneksi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_error!),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: _analyze, child: const Text('Coba lagi')),
              ]),
      ),
    );
  }
}
