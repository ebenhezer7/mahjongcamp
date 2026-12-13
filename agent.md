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

1. **Tema Terkunci (Palet Resmi Pitch Deck MahjongCamp):**
   - Brand Primary Emerald: `#1E7A57` (Tombol utama, highlight menang, aksen aktif)
   - Dark Surface / Deep Forest-Charcoal: `#15201B` (Overlay AR & Card kontras tinggi)
   - Background utama: `#EEF3F8` (Ice Slate bersih)
   - Surface / Card Terang: `#F9FBFD` dengan Border `#DCE6EF`
   - Mint Tint / Soft Accent: `#C4DDD6` & `#52987F`
   - Text Primary: `#15201B`, Text Secondary: `#4B5452`
   - Status Semantik:
     - Emerald `#1E7A57` (Valid / Menang)
     - Soft Emerald `#52987F` (Deteksi Ubin Aktif)
     - Amber `#D97706` (Peringatan / Ubin belum lengkap)
     - Rose `#DC2626` (Error / Kombinasi tidak valid)
2. **Tipografi:** Wajib menggunakan font **`Inter`** melalui paket `google_fonts`.
3. **Konsistensi Layout:** DILARANG merombak struktur navigasi `MainShell` 2-tab (*AR Scan* & *Panduan Ubin*).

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
