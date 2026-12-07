# AGENT.md — Panduan & Guardrail untuk AI Coding Agent

Dokumen ini adalah kontrak kerja wajib bagi setiap AI Coding Agent (Cursor, VS Code Agent, OpenCode, dll.) yang membangun atau memodifikasi repositori **MahjongCamp: AR Scan-to-Score**.

---

## 1. Protokol Awal Sebelum Menulis Kode

Setiap kali menerima instruksi fase baru, Agent **WAJIB**:
1. Memeriksa struktur direktori dan file yang sudah ada terlebih dahulu (`mobile/`, `backend/`, dan root files).
2. Membaca kontrak data (`backend/app/models/tile.py` dan `mobile/lib/core/models/`) serta tema (`mobile/lib/core/theme/app_theme.dart`) sebelum menambah fitur baru.
3. Melaporkan kondisi awal workspace secara singkat jika relevan, tanpa menimpa file konfigurasi yang sudah berjalan baik.

---

## 2. Guardrail Arsitektur & Kontrak Data

- **Pemisahan Fitur:** Gunakan struktur feature-first di `mobile/lib/features/` (`scanner/`, `scoring/`, `cheat_sheet/`) dan struktur berlapis di `backend/app/` (`api/`, `core/`, `models/`, `services/`).
- **Sinkronisasi Skema:** Setiap perubahan pada `TileDetection`, `MeldGroup`, `ScoringResult`, atau `HandValidationStatus` di Pydantic (`backend/`) wajib disinkronkan dengan model Dart (`mobile/`) beserta unit test-nya.
- **Koordinat AR:** Seluruh koordinat *bounding box* antara backend dan frontend wajib dinormalisasi ke rentang `[0.0, 1.0]` relatif terhadap dimensi gambar asli.
- **Modularitas Inferensi:** Jangan mengikat UI langsung ke HTTP client atau TFLite. Selalu gunakan abstraksi `InferenceRepository`.

---

## 3. Guardrail UI/UX (Wajib Dipatuhi)

1. **Tema Terkunci (Modern Clean-Tech Dark Mode):**
   - Background utama: `#0B0F17`
   - Surface / Card: `#131B29`
   - Border halus: `#233044`
   - Aksen kontras tinggi untuk keterbacaan AR di atas meja:
     - Emerald `#10B981` (valid / menang)
     - Cyan `#06B6D4` (deteksi ubin aktif)
     - Amber `#F59E0B` (peringatan / ubin belum lengkap)
     - Rose `#F43F5E` (error / kombinasi tidak valid)
2. **Tipografi:** Wajib menggunakan font **`Inter`** melalui paket `google_fonts`.
3. **Konsistensi Layout:** DILARANG merombak struktur navigasi `MainShell` atau mengganti palet warna ke Light Mode pada fase-fase lanjutan.

---

## 4. Aturan Kualitas Kode (Zero Placeholders)

- **DILARANG keras** menulis komentar jalan pintas seperti `// TODO`, `# TODO`, `FIXME`, `pass`, atau melempar `UnimplementedError()`.
- Seluruh logika inti (normalisasi *bounding box*, backtracking solver Mahjong, perhitungan *Fan*, `CustomPainter`, dan panggilan HTTP) harus ditulis lengkap dan dapat dijalankan.
- Data *mock* atau gambar sintetis hanya diizinkan berada di dalam direktori pengujian (`tests/` atau `test/`), bukan di jalur kode produksi.

---

## 5. Protokol Verifikasi Wajib

Sebelum menyatakan suatu fase selesai, Agent **WAJIB** menjalankan perintah verifikasi yang relevan dengan komponen yang disentuh:

- **Jika menyentuh `backend/`:**
  ```bash
  pytest -v
  ```
- **Jika menyentuh `mobile/`:**
  ```bash
  flutter pub get
  flutter analyze
  flutter test
  ```
- **Laporan Akhir Fase:** Cantumkan daftar lengkap file yang dibuat/diubah serta hasil nyata dari seluruh perintah verifikasi di atas.
