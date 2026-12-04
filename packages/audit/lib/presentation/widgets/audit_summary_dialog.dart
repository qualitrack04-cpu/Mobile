import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AuditSummaryDialog extends StatefulWidget {
  final String initialSummary;

  /// Mengembalikan true kalau berhasil disimpan. Selama Future ini berjalan,
  /// tombol Save dikunci dan sheet tidak bisa ditutup.
  final Future<bool> Function(String summary) onSave;

  const AuditSummaryDialog({
    super.key,
    this.initialSummary = '',
    required this.onSave,
  });

  @override
  State<AuditSummaryDialog> createState() => _AuditSummaryDialogState();
}

class _AuditSummaryDialogState extends State<AuditSummaryDialog> {
  final TextEditingController _summaryController = TextEditingController();
  int _charCount = 0;
  final int _maxChars = 1000;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _summaryController.text = widget.initialSummary;
    _charCount = widget.initialSummary.length;
    _summaryController.addListener(() {
      setState(() => _charCount = _summaryController.text.length);
    });
  }

  @override
  void dispose() {
    _summaryController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return; // cegah tap berulang
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    bool ok;
    try {
      ok = await widget.onSave(_summaryController.text);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;

    if (ok) {
      // _isSaving sengaja dibiarkan true: sheet langsung ditutup dan
      // halaman berpindah ke preview, tombol tidak boleh aktif lagi.
      Navigator.pop(context, true);
    } else {
      setState(() => _isSaving = false); // gagal: boleh coba lagi
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return PopScope(
      // Tombol back / tap di luar sheet diblokir selama proses simpan.
      canPop: !_isSaving,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: 24 + bottomInset,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Complete Audit Details',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F3659),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Divider(color: Colors.grey[200], thickness: 1),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.description_outlined,
                      size: 20, color: Color(0xFF0F3659)),
                  const SizedBox(width: 8),
                  Text(
                    'AUDIT SUMMARY',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: const Color(0xFF0F3659),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _summaryController,
                enabled: !_isSaving,
                maxLines: 6,
                maxLength: _maxChars,
                decoration: InputDecoration(
                  hintText: 'Brief overview of finding...',
                  hintStyle: GoogleFonts.inter(color: Colors.grey[400]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[200]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF0F3659)),
                  ),
                  counterText: '',
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    '$_charCount/$_maxChars characters',
                    style: GoogleFonts.spaceMono(
                      fontSize: 12,
                      color: Colors.grey[400],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _handleSave,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save, color: Colors.white),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF003B5C),
                    disabledBackgroundColor:
                        const Color(0xFF003B5C).withValues(alpha: 0.6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}