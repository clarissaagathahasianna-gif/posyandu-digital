import 'package:flutter/material.dart';

import '../data/kunjungan_model.dart';
import '../widgets/kunjungan_tile.dart';

/// Daftar catatan kunjungan + pencarian + filter kategori.
class KunjunganPage extends StatefulWidget {
  final List<KunjunganItem> items;
  final int pendingCount;
  final bool isSyncing;
  final VoidCallback onAdd;
  final ValueChanged<KunjunganItem> onEdit;
  final ValueChanged<KunjunganItem> onDelete;
  final Future<void> Function() onRefresh;

  const KunjunganPage({
    super.key,
    required this.items,
    required this.pendingCount,
    required this.isSyncing,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onRefresh,
  });

  @override
  State<KunjunganPage> createState() => _KunjunganPageState();
}

class _KunjunganPageState extends State<KunjunganPage> {
  String _query = '';
  String? _kategori; // null = semua

  Future<void> _confirmDelete(KunjunganItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Hapus catatan?'),
        content: Text('Catatan kunjungan "${item.judul}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) widget.onDelete(item);
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final filtered = widget.items.where((n) {
      final matchQuery =
          n.judul.toLowerCase().contains(q) || n.isi.toLowerCase().contains(q);
      final matchKategori = _kategori == null || n.kategori == _kategori;
      return matchQuery && matchKategori;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Kunjungan'),
        actions: [
          if (widget.pendingCount > 0)
            Center(
              child: Text(
                '${widget.pendingCount} tertunda',
                style: const TextStyle(color: Colors.orange),
              ),
            ),
          IconButton(
            tooltip: 'Sinkronkan',
            onPressed: widget.isSyncing ? null : widget.onRefresh,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAdd,
        icon: const Icon(Icons.add),
        label: const Text('Kunjungan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SearchBar(
              hintText: 'Cari inisial warga atau hasil periksa...',
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _kategori == null,
                  onSelected: (_) => setState(() => _kategori = null),
                ),
                for (final k in KunjunganItem.kategoriList) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    avatar: Icon(kategoriIcon(k), size: 18),
                    label: Text(k),
                    selected: _kategori == k,
                    onSelected: (_) => setState(() => _kategori = k),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: widget.onRefresh,
              child: filtered.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 80),
                        Icon(
                          Icons.search_off,
                          size: 56,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.items.isEmpty
                              ? 'Belum ada catatan kunjungan.'
                              : 'Tidak ada catatan yang cocok.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final item = filtered[i];
                        return KunjunganTile(
                          item: item,
                          onTap: () => widget.onEdit(item),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => widget.onEdit(item),
                              ),
                              IconButton(
                                tooltip: 'Hapus',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _confirmDelete(item),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
