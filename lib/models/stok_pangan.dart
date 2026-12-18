class StokPangan {
  final int? id;
  final String? userId;
  final String namaBahan;
  final String jumlah;
  final String statusPakai;
  final DateTime tanggalKadaluarsa;
  final DateTime? createdAt;

  StokPangan({
    this.id,
    this.userId,
    required this.namaBahan,
    required this.jumlah,
    required this.statusPakai,
    required this.tanggalKadaluarsa,
    this.createdAt,
  });

  factory StokPangan.fromMap(Map<String, dynamic> map) {
    return StokPangan(
      id: map['id'] as int?,
      userId: map['user_id'] as String?,
      namaBahan: map['nama_bahan'] as String,
      jumlah: map['jumlah'] as String,
      statusPakai: map['status_pakai'] as String,
      tanggalKadaluarsa: DateTime.parse(map['tanggal_kadaluarsa'] as String),
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nama_bahan': namaBahan,
      'jumlah': jumlah,
      'status_pakai': statusPakai,
      'tanggal_kadaluarsa': tanggalKadaluarsa.toIso8601String().split('T').first,
    };
  }
}