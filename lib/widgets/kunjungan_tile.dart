import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/kunjungan_model.dart';

IconData kategoriIcon(String kategori) => switch (kategori) {
  'Ibu Hamil' => Icons.pregnant_woman,
  'Balita' => Icons.child_care,
  _ => Icons.elderly,
};

String formatTanggal(String yyyyMmDd) {
  final d = DateTime.tryParse(yyyyMmDd);
  return d == null ? yyyyMmDd : DateFormat('d MMM yyyy', 'id_ID').format(d);
}

/// Kartu satu catatan kunjungan.
class KunjunganTile extends StatelessWidget {
  final KunjunganItem item;
  final VoidCallback? onTap;
  final Widget? trailing;

  const KunjunganTile({
    super.key,
    required this.item,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        leading: CircleAvatar(
          backgroundColor: colors.secondaryContainer,
          child: Icon(kategoriIcon(item.kategori), color: colors.secondary),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                item.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: item.dirty ? 'Belum terunggah' : 'Tersinkron',
              child: Icon(
                item.dirty ? Icons.schedule : Icons.cloud_done,
                size: 16,
                color: item.dirty ? Colors.orange : colors.primary,
              ),
            ),
          ],
        ),
        subtitle: Text(
          '${item.kategori} • ${formatTanggal(item.tanggal)}\n${item.isi}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        trailing: trailing,
      ),
    );
  }
}
