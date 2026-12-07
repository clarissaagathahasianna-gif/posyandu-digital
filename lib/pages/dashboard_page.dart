import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/kunjungan_model.dart';
import '../data/kunjungan_repository.dart';
import '../widgets/kunjungan_tile.dart';

String namaKader(User user) {
  final nama = user.userMetadata?['nama'];
  if (nama is String && nama.trim().isNotEmpty) return nama.trim();
  return (user.email ?? 'Kader').split('@').first;
}

/// Dasbor: kunjungan hari ini, catatan tertunda, akses cepat ke form.
class DashboardPage extends StatelessWidget {
  final User user;
  final List<KunjunganItem> items;
  final LocalStats stats;
  final bool isOnline;
  final bool isSyncing;
  final VoidCallback onAddPressed;
  final VoidCallback onSyncPressed;
  final VoidCallback onOpenList;

  const DashboardPage({
    super.key,
    required this.user,
    required this.items,
    required this.stats,
    required this.isOnline,
    required this.isSyncing,
    required this.onAddPressed,
    required this.onSyncPressed,
    required this.onOpenList,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final today = KunjunganRepository.todayString();
    final todayItems = items.where((e) => e.tanggal == today).toList();
    final todayLabel = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Posyandu Digital'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              visualDensity: VisualDensity.compact,
              avatar: isSyncing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      isOnline ? Icons.cloud_done : Icons.cloud_off,
                      size: 16,
                      color: isOnline ? colors.primary : colors.error,
                    ),
              label: Text(
                isSyncing ? 'Sinkron...' : (isOnline ? 'Online' : 'Offline'),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            'Halo, Kader ${namaKader(user)}!',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(todayLabel, style: TextStyle(color: colors.onSurfaceVariant)),
          if (!isOnline) ...[
            const SizedBox(height: 12),
            Card(
              color: colors.errorContainer,
              child: ListTile(
                leading: Icon(Icons.signal_wifi_off, color: colors.error),
                title: const Text('Mode offline'),
                subtitle: const Text(
                  'Catatan tetap tersimpan di HP dan diunggah otomatis '
                  'saat sinyal kembali.',
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Kunjungan Hari Ini',
                  value: '${stats.hariIni}',
                  icon: Icons.home_work_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Catatan Tertunda',
                  value: '${stats.pending}',
                  icon: Icons.cloud_upload_outlined,
                  highlight: stats.pending > 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (final k in KunjunganItem.kategoriList)
                    _MiniStat(
                      label: k,
                      value: todayItems.where((e) => e.kategori == k).length,
                      icon: kategoriIcon(k),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 56,
            child: FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text(
                'Catat Kunjungan Baru',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: isSyncing ? null : onSyncPressed,
                  icon: const Icon(Icons.sync),
                  label: const Text('Sinkronkan'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenList,
                  icon: const Icon(Icons.list_alt),
                  label: const Text('Semua Catatan'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Kunjungan Hari Ini',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (todayItems.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(Icons.event_available, color: colors.outline),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Belum ada kunjungan tercatat hari ini.'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...todayItems
                .take(5)
                .map((item) => KunjunganTile(item: item, onTap: onOpenList)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: highlight ? colors.tertiaryContainer : colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: highlight ? colors.tertiary : colors.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Icon(icon, color: colors.primary, size: 22),
        const SizedBox(height: 4),
        Text(
          '$value',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
