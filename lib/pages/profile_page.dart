import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/kunjungan_model.dart';
import '../data/kunjungan_repository.dart';
import '../utils/snackbar_helper.dart';
import '../widgets/kunjungan_tile.dart';
import 'dashboard_page.dart';

/// Profil kader: info akun, statistik SQLite, sinkronisasi manual, tema.
class ProfilePage extends StatelessWidget {
  final User user;
  final LocalStats stats;
  final bool isDark;
  final bool isOnline;
  final bool isSyncing;
  final DateTime? lastSync;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback onSyncPressed;

  const ProfilePage({
    super.key,
    required this.user,
    required this.stats,
    required this.isDark,
    required this.isOnline,
    required this.isSyncing,
    required this.lastSync,
    required this.onThemeChanged,
    required this.onSyncPressed,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: Text(
          stats.pending > 0
              ? 'Masih ada ${stats.pending} catatan belum terunggah. '
                    'Data tetap tersimpan di HP hingga Anda masuk lagi '
                    'dengan akun yang sama.'
              : 'Anda memerlukan koneksi internet untuk masuk kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      if (context.mounted) ScaffoldMessenger.of(context).clearSnackBars();
      await Supabase.instance.client.auth.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final email = user.email ?? '-';
    final terdaftar = DateTime.tryParse(user.createdAt);
    final fmt = DateFormat('d MMM yyyy, HH:mm', 'id_ID');

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Kader')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.health_and_safety,
                    size: 42,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  namaKader(user),
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(email, style: TextStyle(color: colors.onSurfaceVariant)),
                const SizedBox(height: 6),
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.verified_user, size: 16),
                  label: const Text('Kader Kesehatan Kelurahan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Informasi Akun',
            icon: Icons.badge_outlined,
            children: [
              _InfoRow('ID Kader', '${user.id.substring(0, 8)}…'),
              if (terdaftar != null)
                _InfoRow('Terdaftar', fmt.format(terdaftar.toLocal())),
              _InfoRow('Status Jaringan', isOnline ? 'Online' : 'Offline'),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Statistik Lokal (SQLite)',
            icon: Icons.storage_rounded,
            children: [
              _InfoRow('Total kunjungan', '${stats.total}'),
              _InfoRow('Kunjungan hari ini', '${stats.hariIni}'),
              for (final k in KunjunganItem.kategoriList)
                _InfoRow(
                  k,
                  '${stats.perKategori[k] ?? 0}',
                  icon: kategoriIcon(k),
                ),
              _InfoRow(
                'Menunggu unggah',
                '${stats.pending}',
                highlight: stats.pending > 0,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Sinkronisasi',
            icon: Icons.cloud_sync_outlined,
            children: [
              _InfoRow(
                'Terakhir sinkron',
                lastSync == null ? 'Belum di sesi ini' : fmt.format(lastSync!),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isSyncing ? null : onSyncPressed,
                  icon: isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: Text(
                    isSyncing ? 'Menyinkronkan...' : 'Sinkronkan Sekarang',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
              title: const Text('Mode Gelap'),
              subtitle: const Text('Tersimpan otomatis di perangkat'),
              value: isDark,
              onChanged: (val) {
                onThemeChanged(val);
                SnackbarHelper.showInfo(
                  context,
                  val ? 'Mode gelap diaktifkan.' : 'Mode terang diaktifkan.',
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.error,
              side: BorderSide(color: colors.error),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final bool highlight;

  const _InfoRow(this.label, this.value, {this.icon, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: colors.onSurfaceVariant),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: highlight ? Colors.orange : null,
            ),
          ),
        ],
      ),
    );
  }
}
