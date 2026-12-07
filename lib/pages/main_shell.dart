import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/kunjungan_model.dart';
import '../data/kunjungan_repository.dart';
import '../utils/snackbar_helper.dart';
import '../widgets/kunjungan_form_dialog.dart';
import 'dashboard_page.dart';
import 'kunjungan_page.dart';
import 'profile_page.dart';

/// Kerangka navigasi utama: BottomNav 3 tab + state terpusat + auto-sync.
class MainShell extends StatefulWidget {
  final KunjunganRepository repo;
  final User user;
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  const MainShell({
    super.key,
    required this.repo,
    required this.user,
    required this.isDark,
    required this.onThemeChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  List<KunjunganItem> _items = [];
  LocalStats _stats = LocalStats.empty;
  bool _isSyncing = false;
  bool _isOnline = true;
  DateTime? _lastSync;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  String get _userId => widget.user.id;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initConnectivity();
    _loadLocalAndSync();
  }

  Future<void> _initConnectivity() async {
    final first = await Connectivity().checkConnectivity();
    if (mounted) {
      setState(() => _isOnline = !first.contains(ConnectivityResult.none));
    }
    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final online = !results.contains(ConnectivityResult.none);
      final wasOffline = !_isOnline;
      if (mounted) setState(() => _isOnline = online);
      if (online && wasOffline) _syncNow(silent: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncNow(silent: true);
  }

  // ---------------------------------------------------------------- data

  Future<void> _loadLocal() async {
    final items = await widget.repo.getLocal(_userId);
    final stats = await widget.repo.getStats(_userId);
    if (mounted) {
      setState(() {
        _items = items;
        _stats = stats;
      });
    }
  }

  Future<void> _loadLocalAndSync() async {
    await _loadLocal();
    await _syncNow(silent: true);
  }

  Future<void> _syncNow({bool silent = false}) async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      await widget.repo.sync(_userId);
      _lastSync = DateTime.now();
      await _loadLocal();
      if (mounted && !silent) {
        SnackbarHelper.showSuccess(
          context,
          'Sinkronisasi ke server puskesmas berhasil.',
        );
      }
    } catch (_) {
      await _loadLocal();
      if (mounted && !silent) {
        SnackbarHelper.showError(
          context,
          'Sinkronisasi tertunda. Data tetap aman di perangkat.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  // ---------------------------------------------------------------- CRUD

  Future<void> _openForm({KunjunganItem? editItem}) async {
    final result = await showKunjunganFormDialog(context, editItem: editItem);
    if (result == null) return;

    if (editItem == null) {
      await widget.repo.create(
        userId: _userId,
        judul: result.judul,
        isi: result.isi,
        kategori: result.kategori,
        tanggal: result.tanggal,
      );
      if (mounted) {
        SnackbarHelper.showSuccess(
          context,
          'Kunjungan "${result.judul}" disimpan di perangkat.',
        );
      }
    } else {
      await widget.repo.update(
        editItem,
        judul: result.judul,
        isi: result.isi,
        kategori: result.kategori,
        tanggal: result.tanggal,
      );
      if (mounted) {
        SnackbarHelper.showInfo(context, 'Perubahan kunjungan disimpan.');
      }
    }
    await _loadLocalAndSync();
  }

  Future<void> _deleteWithUndo(KunjunganItem item) async {
    await widget.repo.softDelete(item);
    await _loadLocal();
    if (!mounted) return;
    SnackbarHelper.showUndo(
      context,
      message: 'Kunjungan "${item.judul}" dihapus.',
      onUndo: () async {
        await widget.repo.restore(item);
        await _loadLocal();
        if (mounted) {
          SnackbarHelper.showInfo(context, 'Kunjungan dipulihkan.');
        }
        _syncNow(silent: true);
      },
    );
    _syncNow(silent: true);
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardPage(
            user: widget.user,
            items: _items,
            stats: _stats,
            isOnline: _isOnline,
            isSyncing: _isSyncing,
            onAddPressed: () => _openForm(),
            onSyncPressed: () => _syncNow(),
            onOpenList: () => setState(() => _selectedIndex = 1),
          ),
          KunjunganPage(
            items: _items,
            pendingCount: _stats.pending,
            isSyncing: _isSyncing,
            onAdd: () => _openForm(),
            onEdit: (item) => _openForm(editItem: item),
            onDelete: _deleteWithUndo,
            onRefresh: () => _syncNow(),
          ),
          ProfilePage(
            user: widget.user,
            stats: _stats,
            isDark: widget.isDark,
            isOnline: _isOnline,
            isSyncing: _isSyncing,
            lastSync: _lastSync,
            onThemeChanged: widget.onThemeChanged,
            onSyncPressed: () => _syncNow(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dasbor',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _stats.pending > 0,
              label: Text('${_stats.pending}'),
              child: const Icon(Icons.assignment_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _stats.pending > 0,
              label: Text('${_stats.pending}'),
              child: const Icon(Icons.assignment_rounded),
            ),
            label: 'Kunjungan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
