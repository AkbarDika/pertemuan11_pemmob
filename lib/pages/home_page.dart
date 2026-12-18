import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/stok_pangan.dart';
import '../repositories/stok_pangan_repository.dart';
import 'auth_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _repository = StokPanganRepository();
  List<StokPangan> _daftarStok = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final data = await _repository.getAllStok();
      if (!mounted) return;
      setState(() => _daftarStok = data);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal memuat data: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthPage()),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal logout: $e', isError: true);
    }
  }

  // Dialog Tambah & Edit Data
  Future<void> _showFormDialog({StokPangan? existingItem}) async {
    final formKey = GlobalKey<FormState>();
    final namaController = TextEditingController(text: existingItem?.namaBahan ?? '');
    final jumlahController = TextEditingController(text: existingItem?.jumlah ?? '');
    String statusPakai = existingItem?.statusPakai ?? 'Belum Dipakai';
    DateTime selectedDate =
        existingItem?.tanggalKadaluarsa ?? DateTime.now().add(const Duration(days: 7));

    final List<String> opsiStatus = [
      'Belum Dipakai',
      'Sedang Dipakai',
      'Hampir Habis',
      'Sudah Habis',
    ];

    if (!opsiStatus.contains(statusPakai)) {
      opsiStatus.add(statusPakai);
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(existingItem == null ? 'Tambah Stok Pangan' : 'Edit Stok Pangan'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: namaController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Bahan (mis. Beras, Telur)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Nama bahan wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: jumlahController,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah (mis. 2 kg, 10 butir)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Jumlah wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: statusPakai,
                        decoration: const InputDecoration(
                          labelText: 'Status Pakai',
                          border: OutlineInputBorder(),
                        ),
                        items: opsiStatus
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => statusPakai = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tanggal Kadaluarsa'),
                        subtitle: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedDate = picked);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final itemBaru = StokPangan(
                      namaBahan: namaController.text.trim(),
                      jumlah: jumlahController.text.trim(),
                      statusPakai: statusPakai,
                      tanggalKadaluarsa: selectedDate,
                    );

                    Navigator.of(dialogContext).pop();

                    try {
                      if (existingItem == null) {
                        await _repository.addStok(itemBaru);
                        if (!mounted) return;
                        _showSnackBar('Stok pangan berhasil ditambahkan');
                      } else {
                        await _repository.updateStok(existingItem.id!, itemBaru);
                        if (!mounted) return;
                        _showSnackBar('Stok pangan berhasil diperbarui');
                      }
                      await _loadData();
                    } catch (e) {
                      if (!mounted) return;
                      _showSnackBar('Gagal menyimpan data: $e', isError: true);
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    // Tunggu animasi tutup dialog selesai sebelum dispose controller
    Future.delayed(const Duration(milliseconds: 300), () {
      namaController.dispose();
      jumlahController.dispose();
    });
  }
  // Konfirmasi Hapus (AlertDialog Wajib)
  Future<void> _confirmDelete(StokPangan item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text('Yakin ingin menghapus "${item.namaBahan}" dari daftar stok pangan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && item.id != null) {
      try {
        await _repository.deleteStok(item.id!);
        if (!mounted) return;
        _showSnackBar('Data berhasil dihapus');
        await _loadData();
      } catch (e) {
        if (!mounted) return;
        _showSnackBar('Gagal menghapus data: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = Supabase.instance.client.auth.currentUser?.email ?? '-';

    return Scaffold(
      appBar: AppBar(
        title: const Text('FoodGuard SDG2 - 148'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.green.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              'Login sebagai: $userEmail',
              style: TextStyle(color: Colors.green.shade900, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _daftarStok.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada catatan stok pangan.\nTekan tombol + untuk menambah.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _daftarStok.length,
                        itemBuilder: (context, index) {
                          final item = _daftarStok[index];
                          final expText = DateFormat('dd MMM yyyy').format(item.tanggalKadaluarsa);
                          final isNearExpiry = item.tanggalKadaluarsa
                                  .difference(DateTime.now())
                                  .inDays <=
                              3;

                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isNearExpiry ? Colors.orange : Colors.green,
                                child: const Icon(Icons.fastfood, color: Colors.white),
                              ),
                              title: Text(
                                '${item.namaBahan} (${item.jumlah})',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                'Status: ${item.statusPakai}\nKadaluarsa: $expText',
                              ),
                              isThreeLine: true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () => _showFormDialog(existingItem: item),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _confirmDelete(item),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showFormDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}