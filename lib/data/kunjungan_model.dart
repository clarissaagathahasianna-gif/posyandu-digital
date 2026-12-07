// Model data catatan kunjungan posyandu/lansia.
// judul  = inisial warga (mis. "S.W.")
// isi    = hasil pemeriksaan / tensi (mis. "TD 130/85, BB 58 kg")
class KunjunganItem {
  static const List<String> kategoriList = ['Ibu Hamil', 'Balita', 'Lansia'];

  final String userId;
  final String id;
  final String judul;
  final String isi;
  final String kategori;
  final String tanggal; // format YYYY-MM-DD
  final bool deleted;
  final bool dirty;
  final int revision;

  const KunjunganItem({
    required this.userId,
    required this.id,
    required this.judul,
    required this.isi,
    required this.kategori,
    required this.tanggal,
    this.deleted = false,
    this.dirty = false,
    this.revision = 1,
  });

  factory KunjunganItem.fromSqlite(Map<String, Object?> map) => KunjunganItem(
    userId: map['user_id'] as String,
    id: map['id'] as String,
    judul: map['judul'] as String,
    isi: map['isi'] as String,
    kategori: map['kategori'] as String,
    tanggal: map['tanggal'] as String,
    deleted: (map['deleted'] as int) == 1,
    dirty: (map['dirty'] as int) == 1,
    revision: map['revision'] as int,
  );

  Map<String, Object?> toSqlite() => {
    'user_id': userId,
    'id': id,
    'judul': judul,
    'isi': isi,
    'kategori': kategori,
    'tanggal': tanggal,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
    'revision': revision,
  };

  Map<String, dynamic> toSupabase() => {
    'user_id': userId,
    'id': id,
    'judul': judul,
    'isi': isi,
    'kategori': kategori,
    'tanggal': tanggal,
    'deleted': deleted,
  };
}
