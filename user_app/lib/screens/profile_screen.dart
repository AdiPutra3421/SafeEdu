import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/report_model.dart';
import '../services/api_config.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final List<PengaduanModel> userReports;
  final int? totalReportCount;
  final Future<void> Function()? onRefresh;
  final Future<void> Function()? onLoadMore;
  final bool hasMoreReports;
  final bool isLoadingMoreReports;

  const ProfileScreen({
    super.key,
    required this.userReports,
    this.totalReportCount,
    this.onRefresh,
    this.onLoadMore,
    this.hasMoreReports = false,
    this.isLoadingMoreReports = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {

  void _showReportTrackingDetail(BuildContext context, PengaduanModel report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ID: ${report.id}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.primary),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text(
                report.judul,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain),
              ),
              const SizedBox(height: 6),
              Text(
                  '📍 ${report.lokasiKejadian} • ${formatTimestamp(report.createdAt)}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 20),
              const Text('Tahapan Pelacakan Status',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 12),
              if (report.status == 'ditolak') ...[
                _buildTimelineStep(
                  title: 'Laporan Masuk',
                  subtitle:
                      'Laporan Anda telah berhasil dicatat ke sistem SafeEdu',
                  timestamp: report.createdAt,
                  isDone: true,
                  isCurrent: false,
                ),
                _buildTimelineStep(
                  title: 'Laporan Ditolak',
                  subtitle: (report.alasanPenolakan != null &&
                          report.alasanPenolakan!.isNotEmpty)
                      ? 'Alasan: ${report.alasanPenolakan}'
                      : (report.ulasanPelapor != null &&
                              report.ulasanPelapor!.isNotEmpty)
                          ? 'Alasan: ${report.ulasanPelapor}'
                          : 'Laporan tidak dapat diproses lebih lanjut oleh admin.',
                  timestamp: report.completedAt ??
                      report.assignedAt ??
                      report.verifiedAt ??
                      report.createdAt,
                  isDone: true,
                  isCurrent: true,
                  isLast: true,
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(10),
                    border: const Border(
                        left: BorderSide(color: Color(0xFFDC2626), width: 3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Catatan Penolakan:',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFDC2626))),
                      const SizedBox(height: 2),
                      Text(
                        (report.alasanPenolakan != null &&
                                report.alasanPenolakan!.isNotEmpty)
                            ? report.alasanPenolakan!
                            : (report.ulasanPelapor != null &&
                                    report.ulasanPelapor!.isNotEmpty)
                                ? report.ulasanPelapor!
                                : 'Laporan tidak memenuhi kriteria verifikasi.',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMain),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                _buildTimelineStep(
                  title: 'Laporan Masuk',
                  subtitle:
                      'Laporan Anda telah berhasil dicatat ke sistem SafeEdu',
                  timestamp: report.createdAt,
                  isDone: true,
                  isCurrent: report.status == 'menunggu',
                ),
                _buildTimelineStep(
                  title: 'Verifikasi Tim Admin (Disposisi)',
                  subtitle:
                      'Admin telah memverifikasi dan menugaskan teknisi untuk insiden ini',
                  timestamp: report.assignedAt,
                  isDone:
                      report.status == 'diproses' || report.status == 'selesai',
                  isCurrent: report.status == 'diproses' &&
                      report.penugasanStatus == 'ditugaskan',
                ),
                _buildTimelineStep(
                  title: 'Penanganan oleh Teknisi / Satgas',
                  subtitle: report.penugasanStatus == 'menunggu_konfirmasi'
                      ? 'Teknisi telah mengirim bukti penyelesaian pekerjaan'
                      : 'Petugas lapangan menerima tugas dan sedang melakukan perbaikan',
                  timestamp: report.workedAt,
                  isDone: report.status == 'selesai' ||
                      report.penugasanStatus == 'menunggu_konfirmasi',
                  isCurrent: report.status == 'diproses' &&
                      report.penugasanStatus == 'diterima',
                ),
                _buildTimelineStep(
                  title: 'Menunggu Konfirmasi Admin',
                  subtitle:
                      'Bukti penyelesaian sedang diperiksa oleh admin sebelum laporan ditutup',
                  isDone: report.status == 'selesai',
                  isCurrent: report.status == 'diproses' &&
                      report.penugasanStatus == 'menunggu_konfirmasi',
                ),
                _buildTimelineStep(
                  title: 'Selesai & Dikonfirmasi',
                  subtitle:
                      'Tiket ditutup setelah admin mengonfirmasi bukti pekerjaan',
                  timestamp: report.completedAt,
                  isDone: report.status == 'selesai',
                  isCurrent: report.status == 'selesai',
                  isLast: true,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String? _reportImageUrl(String? fileUrl) {
    if (fileUrl == null || fileUrl.isEmpty) return null;

    final baseUri = Uri.parse(ApiConfig.baseUrl);
    final attachmentUri = Uri.tryParse(fileUrl);
    if (attachmentUri == null) return null;

    final segments = List<String>.from(attachmentUri.pathSegments);
    if (segments.isNotEmpty && segments.first == 'storage') {
      segments.removeAt(0);
    }
    if (segments.length < 2 ||
        segments.first != 'bukti' ||
        segments.any((segment) =>
            segment.isEmpty ||
            segment == '.' ||
            segment == '..' ||
            segment.contains('/') ||
            segment.contains(r'\'))) {
      return null;
    }

    final extension = segments.last.split('.').last.toLowerCase();
    if (!const {'jpg', 'jpeg', 'png'}.contains(extension)) return null;

    final encodedPath = segments.map(Uri.encodeComponent).join('/');
    return baseUri.resolve('/api/gambar/$encodedPath').toString();
  }

  void _showReportImage(String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: SizedBox(
          width: MediaQuery.of(dialogContext).size.width * 0.9,
          height: MediaQuery.of(dialogContext).size.height * 0.75,
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      debugPrint('Error loading report image: $error');
                      return const Center(
                        child: Text('Foto bukti tidak dapat dimuat.'),
                      );
                    },
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  tooltip: 'Tutup foto',
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    String? timestamp,
    required bool isDone,
    required bool isCurrent,
    bool isLast = false,
  }) {
    Color iconColor = isDone
        ? const Color(0xFF10B981)
        : (isCurrent ? AppColors.primary : AppColors.textLight);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone
                    ? const Color(0xFFDCFCE7)
                    : (isCurrent ? AppColors.primaryLight : AppColors.subtle),
                border: Border.all(color: iconColor, width: 1.5),
              ),
              child: Icon(
                isDone
                    ? Icons.check
                    : (isCurrent ? Icons.circle : Icons.circle_outlined),
                size: 12,
                color: iconColor,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 36,
                color: isDone ? const Color(0xFF10B981) : AppColors.border,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDone || isCurrent
                      ? AppColors.textMain
                      : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style:
                    const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
              if (timestamp != null && timestamp.isNotEmpty) ...[
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 12,
                      color: isDone
                          ? const Color(0xFF047857)
                          : (isCurrent
                              ? AppColors.primary
                              : AppColors.textLight),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      formatTimestamp(timestamp),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDone
                            ? const Color(0xFF047857)
                            : (isCurrent
                                ? AppColors.primary
                                : AppColors.textLight),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _editNameDialog() async {
    final currentName = AuthService.instance.nama ?? '';
    final nameController = TextEditingController(text: currentName);
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.edit_rounded, color: AppColors.primary, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Ubah Nama Lengkap',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Masukkan nama lengkap pelapor yang baru.',
                      style:
                          TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: nameController,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'[a-zA-Z0-9\s!():?,./]')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Nama tidak boleh kosong.';
                        }
                        if (val.trim().length < 3) {
                          return 'Nama minimal 3 karakter.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('Batal',
                      style: TextStyle(color: AppColors.textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSaving = true);

                          final error =
                              await AuthService.instance.updateProfile(
                            nama: nameController.text.trim(),
                          );

                          if (!dialogCtx.mounted) return;
                          setDialogState(() => isSaving = false);

                          if (error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(error),
                                backgroundColor: AppColors.statusDangerText,
                              ),
                            );
                          } else {
                            Navigator.pop(ctx);
                            if (mounted) {
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Nama berhasil diperbarui!'),
                                  backgroundColor: AppColors.statusSuccessText,
                                ),
                              );
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _changePasswordDialog() async {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    bool obscureOld = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.lock_reset_rounded,
                      color: AppColors.primary, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Ganti Kata Sandi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: currentPasswordController,
                        obscureText: obscureOld,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi Saat Ini',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(obscureOld
                                ? Icons.visibility_off
                                : Icons.visibility),
                            onPressed: () => setDialogState(
                                () => obscureOld = !obscureOld),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return 'Kata sandi saat ini wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: obscureNew,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi Baru',
                          prefixIcon: const Icon(Icons.key_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(obscureNew
                                ? Icons.visibility_off
                                : Icons.visibility),
                            onPressed: () => setDialogState(
                                () => obscureNew = !obscureNew),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.length < 6) {
                            return 'Kata sandi minimal 6 karakter.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: confirmPasswordController,
                        obscureText: obscureConfirm,
                        decoration: InputDecoration(
                          labelText: 'Konfirmasi Kata Sandi Baru',
                          prefixIcon: const Icon(Icons.check_circle_outline),
                          suffixIcon: IconButton(
                            icon: Icon(obscureConfirm
                                ? Icons.visibility_off
                                : Icons.visibility),
                            onPressed: () => setDialogState(
                                () => obscureConfirm = !obscureConfirm),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (val) {
                          if (val != newPasswordController.text) {
                            return 'Konfirmasi kata sandi tidak cocok.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('Batal',
                      style: TextStyle(color: AppColors.textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSaving = true);

                          final currentName =
                              AuthService.instance.nama ?? 'User SafeEdu';
                          final error =
                              await AuthService.instance.updateProfile(
                            nama: currentName,
                            currentPassword:
                                currentPasswordController.text.trim(),
                            newPassword: newPasswordController.text.trim(),
                          );

                          if (!dialogCtx.mounted) return;
                          setDialogState(() => isSaving = false);

                          if (error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(error),
                                backgroundColor: AppColors.statusDangerText,
                              ),
                            );
                          } else {
                            Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Kata sandi berhasil diperbarui!'),
                                  backgroundColor: AppColors.statusSuccessText,
                                ),
                              );
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailingWidget,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.subtle,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.textMain, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textMain,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textMuted,
        ),
      ),
      trailing: trailingWidget ??
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textLight,
            size: 20,
          ),
      onTap: onTap,
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.statusDangerText),
            SizedBox(width: 10),
            Text(
              'Keluar Akun',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textMain,
              ),
            ),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun SafeEdu? Anda perlu login kembali untuk mengakses pelaporan.',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusDangerText,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await AuthService.instance.logout();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Profil & Riwayat'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await AuthService.instance.reloadProfile();
          if (widget.onRefresh != null) await widget.onRefresh!();
          if (mounted) setState(() {});
        },
        color: AppColors.primary,
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.axis == Axis.vertical &&
                notification.metrics.extentAfter < 300 &&
                widget.hasMoreReports &&
                !widget.isLoadingMoreReports) {
              widget.onLoadMore?.call();
            }
            return false;
          },
          child: _buildContent(context),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final userName = AuthService.instance.nama?.isNotEmpty == true
        ? AuthService.instance.nama!
        : 'User SafeEdu';
    final email = AuthService.instance.email ?? '-';

    final nameParts = userName.trim().split(RegExp(r'\s+'));
    final initials = nameParts.length > 1
        ? '${nameParts[0][0]}${nameParts[1][0]}'.toUpperCase()
        : (nameParts.isNotEmpty && nameParts[0].isNotEmpty
            ? nameParts[0][0].toUpperCase()
            : 'US');

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Profile Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    // Avatar
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryLight,
                        border: Border.all(color: AppColors.primary, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          initials,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  userName,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMain),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.statusSuccessBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'User Aktif',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.statusSuccessText),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(email,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Pengaturan Akun & Keamanan
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Pengaturan Akun & Keamanan',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textMain,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _buildSettingsTile(
                  icon: Icons.lock_reset_rounded,
                  title: 'Ganti Kata Sandi',
                  subtitle: 'Ubah kata sandi login untuk keamanan akun',
                  trailingWidget: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Ubah',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  onTap: _changePasswordDialog,
                ),
                const Divider(height: 1, indent: 56, color: AppColors.border),
                _buildSettingsTile(
                  icon: Icons.badge_outlined,
                  title: 'Ubah Nama Lengkap',
                  subtitle: 'Perbarui nama tampilan akun pelapor',
                  onTap: _editNameDialog,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Section: Riwayat Laporan Saya
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Riwayat Laporan Saya',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${widget.totalReportCount ?? widget.userReports.length} Laporan',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          widget.userReports.isEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.inbox_outlined,
                          size: 36, color: AppColors.primary),
                      SizedBox(height: 12),
                      Text(
                        'Belum ada laporan yang dikirimkan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMain,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Laporan yang Anda buat akan muncul di sini.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: widget.userReports.length +
                      (widget.hasMoreReports || widget.isLoadingMoreReports
                          ? 1
                          : 0),
                  itemBuilder: (context, index) {
                    if (index == widget.userReports.length) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: widget.isLoadingMoreReports
                              ? const CircularProgressIndicator()
                              : TextButton(
                                  onPressed: widget.onLoadMore,
                                  child: const Text('Muat laporan lainnya'),
                                ),
                        ),
                      );
                    }
                    final rep = widget.userReports[index];
                    final reportImageUrl = _reportImageUrl(rep.fileBuktiUrl);

                    Color statusBg = AppColors.statusPendingBg;
                    Color statusText = AppColors.statusPendingText;
                    if (rep.status == 'diproses') {
                      statusBg = AppColors.statusProcessBg;
                      statusText = AppColors.statusProcessText;
                    } else if (rep.status == 'selesai') {
                      statusBg = AppColors.statusSuccessBg;
                      statusText = AppColors.statusSuccessText;
                    } else if (rep.status == 'ditolak') {
                      statusBg = AppColors.statusDangerBg;
                      statusText = AppColors.statusDangerText;
                    }

                    return Card(
                      child: ListTile(
                        leading: reportImageUrl == null
                            ? null
                            : Tooltip(
                                message: 'Lihat foto bukti',
                                child: InkWell(
                                  onTap: () => _showReportImage(reportImageUrl),
                                  borderRadius: BorderRadius.circular(8),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      reportImageUrl,
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        debugPrint(
                                            'Error loading report thumbnail: $error');
                                        return Container(
                                          width: 56,
                                          height: 56,
                                          color: AppColors.subtle,
                                          alignment: Alignment.center,
                                          child: const Icon(
                                            Icons.broken_image_outlined,
                                            color: AppColors.textMuted,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        title: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: rep.kategoriJenis == 'fasilitas'
                                    ? AppColors.facilityBg
                                    : AppColors.ethicsBg,
                              ),
                              child: Text(
                                rep.kategoriJenis == 'fasilitas'
                                    ? 'Fasilitas'
                                    : 'Kode Etik',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: rep.kategoriJenis == 'fasilitas'
                                      ? AppColors.facilityText
                                      : AppColors.ethicsText,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                rep.judul,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('📍 ${rep.lokasiKejadian}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.textMuted)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(formatTimestamp(rep.createdAt),
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textLight)),
                                Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    rep.penugasanStatus == 'menunggu_konfirmasi'
                                        ? 'MENUNGGU ADMIN'
                                        : rep.status.toUpperCase(),
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: statusText),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => _showReportTrackingDetail(context, rep),
                      ),
                    );
                  },
                ),

          const SizedBox(height: 24),

          // Tombol Logout
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.logout_rounded,
                  color: AppColors.statusDangerText, size: 20),
              label: const Text(
                'Keluar dari Akun',
                style: TextStyle(
                  color: AppColors.statusDangerText,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(
                    color: Color(0xFFFCA5A5), width: 1.2),
                backgroundColor: const Color(0xFFFEF2F2),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _confirmLogout,
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
