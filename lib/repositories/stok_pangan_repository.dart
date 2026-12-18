import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/stok_pangan.dart';

class StokPanganRepository {
  final SupabaseClient _client = Supabase.instance.client;
  static const String _tableName = 'stok_pangan';

  // READ: Ambil semua stok pangan milik user yang sedang login (difilter otomatis oleh RLS)
  Future<List<StokPangan>> getAllStok() async {
    final response = await _client
        .from(_tableName)
        .select('id, user_id, nama_bahan, jumlah, status_pakai, tanggal_kadaluarsa, created_at')
        .order('tanggal_kadaluarsa', ascending: true);

    return (response as List)
        .map((item) => StokPangan.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  // CREATE: Tambah stok pangan baru
  Future<void> addStok(StokPangan stok) async {
    await _client.from(_tableName).insert(stok.toMap());
  }

  // UPDATE: Ubah data stok pangan berdasarkan id
  Future<void> updateStok(int id, StokPangan stok) async {
    await _client.from(_tableName).update(stok.toMap()).eq('id', id);
  }

  // DELETE: Hapus data stok pangan berdasarkan id
  Future<void> deleteStok(int id) async {
    await _client.from(_tableName).delete().eq('id', id);
  }
}