import 'package:flutter/material.dart';

class _GuardEntry {
  _GuardEntry(this.key, this.isValid, this.focusNode, this.message);
  final GlobalKey key;
  final bool Function() isValid;
  final FocusNode? focusNode;
  final String message;
}

/// Mengumpulkan field form (urut dari atas ke bawah) supaya tombol submit
/// yang disabled bisa mengarahkan user ke field pertama yang belum valid.
class FormGuard extends ChangeNotifier {
  final List<_GuardEntry> _entries = [];
  bool _submitAttempted = false;

  /// True setelah user menekan tombol submit yang masih disabled.
  bool get submitAttempted => _submitAttempted;

  /// Daftarkan field sesuai urutan tampil. Pasang GlobalKey yang
  /// dikembalikan ke widget pembungkus field tersebut.
  /// [message] dipakai untuk notifikasi saat field ini yang belum valid.
  GlobalKey register({
    required bool Function() isValid,
    required String message,
    FocusNode? focusNode,
  }) {
    final key = GlobalKey();
    _entries.add(_GuardEntry(key, isValid, focusNode, message));
    return key;
  }

  /// Dipanggil saat tombol disabled ditekan. Menampilkan notifikasi sesuai
  /// field, lalu scroll (dan fokus) ke field pertama yang belum valid.
  /// Mengembalikan true kalau semua field sudah valid.
  Future<bool> validateAndFocus() async {
    _submitAttempted = true;
    notifyListeners();

    for (final e in _entries) {
      if (e.isValid()) continue;

      final ctx = e.key.currentContext;
      if (ctx == null) return false;

      ScaffoldMessenger.maybeOf(ctx)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(e.message)),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );

      if (e.focusNode == null) FocusManager.instance.primaryFocus?.unfocus();
      await Scrollable.ensureVisible(
        ctx,
        alignment: 0.15,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      e.focusNode?.requestFocus();
      return false;
    }
    return true;
  }
}

/// Pesan di bawah TextField: minimal & maksimal karakter.
///
/// - Tidak tampil sebelum field pernah diketik (kecuali submit sudah dicoba).
/// - Setelah diketik, pesan "minimal" tetap tampil walau fokus pindah.
/// - Counter tampil saat field fokus; peringatan maksimal tampil saat penuh.
class CharLimitHint extends StatefulWidget {
  const CharLimitHint({
    super.key,
    required this.controller,
    required this.focusNode,
    this.guard,
    this.minLength,
    this.maxLength,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final FormGuard? guard;
  final int? minLength;
  final int? maxLength;

  @override
  State<CharLimitHint> createState() => _CharLimitHintState();
}

class _CharLimitHintState extends State<CharLimitHint> {
  bool _touched = false;
  late String _lastText;

  @override
  void initState() {
    super.initState();
    _lastText = widget.controller.text;
    widget.controller.addListener(_onText);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  /// Touched hanya kalau teks berubah saat field sedang fokus (diketik user),
  /// bukan karena nilai awal di mode edit.
  void _onText() {
    final text = widget.controller.text;
    if (text == _lastText) return;
    _lastText = text;
    if (!_touched && widget.focusNode.hasFocus) _touched = true;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.controller,
        widget.focusNode,
        if (widget.guard != null) widget.guard!,
      ]),
      builder: (context, _) {
        final raw = widget.controller.text.length;
        final trimmed = widget.controller.text.trim().length;
        final min = widget.minLength;
        final max = widget.maxLength;
        final show = _touched || (widget.guard?.submitAttempted ?? false);

        String? message;
        Color color = Colors.transparent;

        if (min != null && trimmed < min && show) {
          message = trimmed == 0 && raw == 0
              ? 'Required (Min. $min characters)'
              : 'Min. $min characters ($trimmed/$min)';
          color = Colors.red;
        } else if (max != null && raw >= max) {
          message = 'Maximum $max characters reached';
          color = Colors.orange;
        } else if (max != null && widget.focusNode.hasFocus) {
          message = '$raw/$max characters';
          color = Colors.black38;
        }

        if (message == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(message, style: TextStyle(fontSize: 11, color: color)),
        );
      },
    );
  }
}

/// Pesan error untuk field non-teks (dropdown, tanggal, dll). Hanya tampil
/// setelah user mencoba submit.
class GuardedErrorText extends StatelessWidget {
  const GuardedErrorText({
    super.key,
    required this.guard,
    required this.invalid,
    required this.message,
  });

  final FormGuard guard;
  final bool Function() invalid;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: guard,
      builder: (context, _) {
        if (!guard.submitAttempted || !invalid()) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            message,
            style: const TextStyle(fontSize: 11, color: Colors.red),
          ),
        );
      },
    );
  }
}

/// Membungkus tombol yang tampilannya disabled agar tetap bisa menangkap tap.
class BlockedTapDetector extends StatelessWidget {
  const BlockedTapDetector({
    super.key,
    required this.blocked,
    required this.onBlockedTap,
    required this.child,
  });

  final bool blocked;
  final VoidCallback onBlockedTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!blocked) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onBlockedTap,
      child: AbsorbPointer(child: child),
    );
  }
}