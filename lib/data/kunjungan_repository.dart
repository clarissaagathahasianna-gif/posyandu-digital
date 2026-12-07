import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'kunjungan_model.dart';

/// Statistik lokal SQLite milik satu kader.
class LocalStats {
  final int total;
  final int hariIni;
  final int pending;
  final Map<String, int> perKategori;

  const LocalStats({
    required this.total,
    required this.hariIni,
    required this.pending,
    required this.perKategori,
  });

  static const empty = LocalStats(
    total: 0,
    hariIni: 0,
    pending: 0,
    perKategori: {},
  );
}

/// Pengelola SQLite lokal + mesin sinkronisasi upload-then-download ke Supabase.
class KunjunganRepository {
  static const String _table = 'kunjungan_lokal';
  static const String remoteTable = 'kunjungan_posyandu';

  final SupabaseClient _supabase;
  final _uuid = const Uuid();
  Database? _db;

  KunjunganRepository(this._supabase);

  Future<void> initDatabase() async {
    final String dbPath;
    if (kIsWeb) {
      // Chrome: SQLite versi WebAssembly (web/sqlite3.wasm + web/sqflite_sw.js),
      // data tersimpan di IndexedDB browser.
      databaseFactory = databaseFactoryFfiWeb;
      dbPath = 'posyandu_offline.db';
    } else {
      dbPath = p.join(await getDatabasesPath(), 'posyandu_offline.db');
    }
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE $_table (
            user_id TEXT NOT NULL,
            id TEXT NOT NULL,
            judul TEXT NOT NULL,
            isi TEXT NOT NULL,
            kategori TEXT NOT NULL DEFAULT 'Lansia',
            tanggal TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1,
            revision INTEGER NOT NULL DEFAULT 1,
            PRIMARY KEY (user_id, id)
          )
        ''');
      },
    );
  }

  Database get _database => _db!;

  static String todayString() =>
      DateTime.now().toIso8601String().substring(0, 10);

  Future<List<KunjunganItem>> getLocal(String userId) async {
    final rows = await _database.query(
      _table,
      where: 'user_id = ? AND deleted = 0',
      whereArgs: [userId],
      orderBy: 'tanggal DESC, revision DESC',
    );
    return rows.map(KunjunganItem.fromSqlite).toList();
  }

  Future<int> countPending(String userId) async {
    final res = await _database.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $_table WHERE user_id = ? AND dirty = 1',
      [userId],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<LocalStats> getStats(String userId) async {
    final total =
        Sqflite.firstIntValue(
          await _database.rawQuery(
            'SELECT COUNT(*) FROM $_table WHERE user_id = ? AND deleted = 0',
            [userId],
          ),
        ) ??
        0;
    final hariIni =
        Sqflite.firstIntValue(
          await _database.rawQuery(
            'SELECT COUNT(*) FROM $_table '
            'WHERE user_id = ? AND deleted = 0 AND tanggal = ?',
            [userId, todayString()],
          ),
        ) ??
        0;
    final pending = await countPending(userId);
    final rows = await _database.rawQuery(
      'SELECT kategori, COUNT(*) AS cnt FROM $_table '
      'WHERE user_id = ? AND deleted = 0 GROUP BY kategori',
      [userId],
    );
    final perKategori = {
      for (final k in KunjunganItem.kategoriList) k: 0,
      for (final r in rows) r['kategori'] as String: r['cnt'] as int,
    };
    return LocalStats(
      total: total,
      hariIni: hariIni,
      pending: pending,
      perKategori: perKategori,
    );
  }

  Future<KunjunganItem> create({
    required String userId,
    required String judul,
    required String isi,
    required String kategori,
    required String tanggal,
  }) async {
    final item = KunjunganItem(
      userId: userId,
      id: _uuid.v4(),
      judul: judul.trim(),
      isi: isi.trim(),
      kategori: kategori,
      tanggal: tanggal,
      dirty: true,
      revision: 1,
    );
    await _database.insert(_table, item.toSqlite());
    return item;
  }

  Future<void> update(
    KunjunganItem existing, {
    required String judul,
    required String isi,
    required String kategori,
    required String tanggal,
  }) async {
    await _database.update(
      _table,
      {
        'judul': judul.trim(),
        'isi': isi.trim(),
        'kategori': kategori,
        'tanggal': tanggal,
        'dirty': 1,
        'revision': existing.revision + 1,
      },
      where: 'user_id = ? AND id = ?',
      whereArgs: [existing.userId, existing.id],
    );
  }

  /// Soft delete: baris tetap ada dengan deleted = 1 agar status hapus ikut
  /// terkirim ke server saat sinkronisasi.
  Future<void> softDelete(KunjunganItem item) async {
    await _database.update(
      _table,
      {'deleted': 1, 'dirty': 1, 'revision': item.revision + 1},
      where: 'user_id = ? AND id = ?',
      whereArgs: [item.userId, item.id],
    );
  }

  /// Dipakai oleh tombol UNDO pada Snackbar.
  Future<void> restore(KunjunganItem item) async {
    await _database.update(
      _table,
      {'deleted': 0, 'dirty': 1, 'revision': item.revision + 2},
      where: 'user_id = ? AND id = ?',
      whereArgs: [item.userId, item.id],
    );
  }

  Future<void> sync(String userId) async {
    // 1. Unggah baris dirty milik kader aktif.
    final dirtyRows = await _database.query(
      _table,
      where: 'user_id = ? AND dirty = 1',
      whereArgs: [userId],
    );
    for (final row in dirtyRows) {
      final item = KunjunganItem.fromSqlite(row);
      await _supabase
          .from(remoteTable)
          .upsert(item.toSupabase(), onConflict: 'user_id,id');
      // Bersihkan dirty hanya jika revision belum berubah selama upload.
      await _database.update(
        _table,
        {'dirty': 0},
        where: 'user_id = ? AND id = ? AND revision = ?',
        whereArgs: [userId, item.id, item.revision],
      );
    }

    // 2. Unduh data cloud milik kader aktif, pertahankan baris lokal dirty.
    final remote = await _supabase
        .from(remoteTable)
        .select('user_id, id, judul, isi, kategori, tanggal, deleted')
        .eq('user_id', userId);

    await _database.transaction((txn) async {
      for (final r in remote) {
        final existing = await txn.query(
          _table,
          columns: ['dirty', 'revision'],
          where: 'user_id = ? AND id = ?',
          whereArgs: [userId, r['id']],
        );
        if (existing.isNotEmpty && (existing.first['dirty'] as int) == 1) {
          continue; // Jangan timpa perubahan lokal yang belum terkirim.
        }
        final rev = existing.isEmpty ? 1 : (existing.first['revision'] as int);
        await txn.insert(_table, {
          'user_id': r['user_id'],
          'id': r['id'],
          'judul': r['judul'],
          'isi': r['isi'],
          'kategori': r['kategori'] ?? 'Lansia',
          'tanggal': r['tanggal'],
          'deleted': (r['deleted'] as bool) ? 1 : 0,
          'dirty': 0,
          'revision': rev,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
