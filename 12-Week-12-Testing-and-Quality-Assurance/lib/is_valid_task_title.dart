/// Fungsi validasi judul tugas
///
/// Memeriksa aturan bisnis: judul tugas harus berisi teks
/// setelah spasi di awal dan akhir diabaikan.
bool isValidTaskTitle(String value) {
  return value.trim().isNotEmpty;
}
