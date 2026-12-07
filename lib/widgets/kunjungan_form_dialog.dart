import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/kunjungan_model.dart';

/// Hasil isian form kunjungan.
class KunjunganFormResult {
  final String judul;
  final String isi;
  final String kategori;
  final String tanggal;

  const KunjunganFormResult({
    required this.judul,
    required this.isi,
    required this.kategori,
    required this.tanggal,
  });
}

/// Menampilkan AlertDialog form kunjungan. Mengembalikan null jika dibatalkan.
Future<KunjunganFormResult?> showKunjunganFormDialog(
  BuildContext context, {
  KunjunganItem? editItem,
}) {
  return showDialog<KunjunganFormResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => KunjunganFormDialog(editItem: editItem),
  );
}

class KunjunganFormDialog extends StatefulWidget {
  final KunjunganItem? editItem;
  const KunjunganFormDialog({super.key, this.editItem});

  @override
  State<KunjunganFormDialog> createState() => _KunjunganFormDialogState();
}

class _KunjunganFormDialogState extends State<KunjunganFormDialog> {
  late final TextEditingController _judulCtrl;
  late final TextEditingController _isiCtrl;
  late String _kategori;
  late DateTime _tanggal;
  String? _judulError;
  String? _isiError;

  @override
  void initState() {
    super.initState();
    final e = widget.editItem;
    _judulCtrl = TextEditingController(text: e?.judul ?? '');
    _isiCtrl = TextEditingController(text: e?.isi ?? '');
    _kategori = e?.kategori ?? KunjunganItem.kategoriList.last;
    _tanggal = e != null
        ? DateTime.tryParse(e.tanggal) ?? DateTime.now()
        : DateTime.now();
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _isiCtrl.dispose();
    super.dispose();
  }

  String get _hintIsi => switch (_kategori) {
    'Balita' => 'Contoh: BB 11,2 kg, TB 82 cm, LK 46 cm, imunisasi lengkap',
    'Ibu Hamil' =>
      'Contoh: UK 28 mgg, TD 110/70, BB 60 kg, LiLA 25 cm, Fe rutin',
    _ => 'Contoh: TD 140/90, GDS 160, keluhan pusing, rujuk pustu',
  };

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d != null) setState(() => _tanggal = d);
  }

  void _save() {
    final judul = _judulCtrl.text.trim();
    final isi = _isiCtrl.text.trim();
    setState(() {
      _judulError = judul.isEmpty ? 'Inisial warga wajib diisi' : null;
      _isiError = isi.isEmpty ? 'Hasil pemeriksaan wajib diisi' : null;
    });
    if (_judulError != null || _isiError != null) return;

    Navigator.pop(
      context,
      KunjunganFormResult(
        judul: judul,
        isi: isi,
        kategori: _kategori,
        tanggal: DateFormat('yyyy-MM-dd').format(_tanggal),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.editItem != null;
    final tanggalLabel = DateFormat(
      'EEEE, d MMM yyyy',
      'id_ID',
    ).format(_tanggal);

    return AlertDialog(
      icon: Icon(isEdit ? Icons.edit_note_rounded : Icons.post_add_rounded),
      title: Text(isEdit ? 'Edit Kunjungan' : 'Catat Kunjungan'),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: [
                for (final k in KunjunganItem.kategoriList)
                  ButtonSegment(value: k, label: Text(k)),
              ],
              selected: {_kategori},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _kategori = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _judulCtrl,
              maxLength: 20,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Inisial Warga',
                hintText: 'Contoh: S.W. (RT 03)',
                prefixIcon: const Icon(Icons.person_outline),
                errorText: _judulError,
              ),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _isiCtrl,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: 'Hasil Pemeriksaan / Tensi',
                hintText: _hintIsi,
                hintMaxLines: 3,
                alignLabelWithHint: true,
                errorText: _isiError,
              ),
            ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(tanggalLabel),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Simpan'),
        ),
      ],
    );
  }
}
