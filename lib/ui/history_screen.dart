import 'package:flutter/material.dart';
import 'api.dart';
import 'app_session.dart';
import 'app_theme.dart';
import 'age_input_sheet.dart';
import 'skin_analysis_screen.dart';

/// Riwayat scan saja. Perbandingan before–after ada di halaman tersendiri.
class HistoryScreen extends StatefulWidget {
  final String userName;
  final String userEmail;
  final String age;
  final String gender;

  HistoryScreen({
    super.key,
    this.userName = "Pengguna",
    this.userEmail = "email@domain.com",
    this.age = "-",
    this.gender = "-",
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _deletingId;

  final _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<void> _confirmDelete(ScanRecord r) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus riwayat scan?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Hasil scan tanggal ${formatTanggal(r.date)} beserta fotonya akan dihapus permanen.',
          style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Batal', style: TextStyle(color: AppColors.inkSoft)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Hapus', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _deletingId = r.id);
    try {
      if (_uuidRegex.hasMatch(r.id)) {
        await Api.send('DELETE', '/scans/${r.id}');
        await AppSession.instance.loadHistory();
      } else {
        AppSession.instance.removeScanLocal(r.id);
        await AppSession.instance.loadHistory();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Riwayat scan berhasil dihapus')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ApiException ? e.message : 'Gagal menghapus riwayat scan',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _deletingId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scans = AppSession.instance.scans;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Riwayat scan',
                subtitle: 'Semua hasil scan yang tersimpan.',
                showBack: Navigator.canPop(context),
              ),
              SizedBox(height: 20),
              if (scans.isEmpty)
                _buildEmpty()
              else ...[
                SoftCard(
                  gradient: kHeroGradient,
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child:
                            Icon(Icons.history_rounded, color: AppColors.coral),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${scans.length} scan tersimpan',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w800)),
                            SizedBox(height: 2),
                            Text('Terakhir ${formatTanggal(scans.first.date)}',
                                style: TextStyle(fontSize: 12.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 18),
                for (final r in scans) ...[
                  _buildScanCard(r),
                  SizedBox(height: 12),
                ],
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: 2),
    );
  }

  Widget _buildScanCard(ScanRecord r) {
    final isDeleting = _deletingId == r.id;

    return SoftCard(
      radius: 20,
      padding: EdgeInsets.all(14),
      onTap: isDeleting
          ? null
          : () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SkinAnalysisScreen(record: r)),
              ).then((_) {
                if (mounted) setState(() {});
              }),
      child: Row(
        children: [
          ScanThumb(imagePath: r.imagePath, size: 60),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(formatTanggal(r.date),
                          style: TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800)),
                    ),
                    if (r.age != null)
                      Text('${r.age} th',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.inkSoft)),
                  ],
                ),
                SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Pill(r.skinType,
                        background: Color(0xFFF6EFEB),
                        foreground: AppColors.inkSoft),
                    for (final p in r.problems) Pill(p),
                  ],
                ),
              ],
            ),
          ),
          if (isDeleting)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.coral,
                ),
              ),
            )
          else
            IconButton(
              onPressed: () => _confirmDelete(r),
              icon: Icon(Icons.delete_outline_rounded,
                  color: Colors.redAccent, size: 22),
              tooltip: 'Hapus scan',
              visualDensity: VisualDensity.compact,
            ),
          Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return SoftCard(
      padding: EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(Icons.history_toggle_off_rounded,
              size: 46, color: AppColors.coral),
          SizedBox(height: 14),
          Text('Belum ada riwayat scan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          SizedBox(height: 6),
          Text('Hasil scan akan tersimpan di sini.',
              style: TextStyle(fontSize: 13, color: AppColors.inkSoft)),
          SizedBox(height: 18),
          PrimaryButton(
            label: 'Mulai scan',
            icon: Icons.camera_alt_rounded,
            onPressed: () => startScanWithAge(context),
          ),
        ],
      ),
    );
  }
}