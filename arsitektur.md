# Arsitektur Sistem — MahjongCamp: AR Scan-to-Score

Dokumen ini menjelaskan rancangan teknis menyeluruh untuk prototipe MVP **MahjongCamp: AR Scan-to-Score**, mencakup arsitektur modular *mobile-to-backend*, pipeline Computer Vision, algoritma Rule & Scoring Engine, kontrak API, serta standar desain antarmuka.

---

## 1. Gambaran Umum Arsitektur

Aplikasi dirancang menggunakan pola **modular client-server** dengan abstraksi `InferenceRepository` di sisi Flutter. Pendekatan ini memungkinkan prototipe demo berjalan dengan akurasi tinggi melalui FastAPI + YOLO/Roboflow, sekaligus siap dialihkan ke inferensi *on-device* (`.tflite`) tanpa mengubah logika UI.

```mermaid
flowchart LR
    Cam["Kamera / Galeri (Flutter)"] --> Repo["InferenceRepository"]
    Repo -->|"POST /api/v1/scan-and-score"| API["FastAPI Backend"]
    API --> CV["MahjongDetectorService (YOLO / Roboflow)"]
    CV -->|"42-Class Detections + BBox [0..1]"| Engine["MahjongScoringEngine"]
    Engine -->|"Melds, Fan, Beginner Explanation"| API
    API -->|"JSON Response"| Repo
    Repo --> UI["ArBoundingBoxPainter & ScoreDetailSheet"]
```

---

## 2. Komponen Mobile Frontend (`mobile/`)

### Manajemen State & Modularitas
- **State Management:** `flutter_riverpod` mengelola siklus pemindaian (`idle`, `scanning`, `analyzing`, `result_ready`, `error`), daftar deteksi aktif, serta status mode demo (*live camera* vs *gallery image*).
- **Abstraksi Inferensi (`InferenceRepository`):**
  - `RemoteFastApiInference`: Mengirim gambar (`multipart/form-data`) ke backend FastAPI dengan dukungan konfigurasi `API_BASE_URL` dinamis saat demo.
  - `OnDeviceTfliteInference`: Antarmuka cadangan terstruktur untuk eksekusi model `.tflite` langsung di perangkat.

### Lapisan AR & Desain Visual
- **Kamera & Galeri:** Menggunakan paket `camera` untuk *live preview* dan `image_picker` untuk mode demo galeri.
- **AR Overlay (`ArBoundingBoxPainter`):**
  - Menggunakan `CustomPainter` di atas preview kamera/gambar.
  - Menerima koordinat *bounding box* ternormalisasi `[0.0, 1.0]` (`x`, `y`, `width`, `height`) sehingga posisi kotak presisi di berbagai rasio layar ponsel.
  - Menampilkan label kode ubin singkat + tingkat keyakinan (*confidence*) dengan latar gelap semi-transparan (`#0B0F17`, opacity `0.85`).
- **Sistem Desain (Modern Clean-Tech Dark Mode):**
  - **Font:** `Inter` (`google_fonts`).
  - **Palet Warna:**
    - Background Utama: `#0B0F17`
    - Surface / Card: `#131B29`
    - Border Halus: `#233044`
    - Emerald (`#10B981`): Tangan menang / kombinasi valid
    - Cyan (`#06B6D4`): Deteksi ubin aktif
    - Amber (`#F59E0B`): Peringatan / butuh ubin tambahan
    - Rose (`#F43F5E`): Error / tangan tidak valid

---

## 3. Pipeline Computer Vision (`backend/app/services/inference.py`)

### Taksonomi 42 Kelas Ubin Mahjong
Setiap kelas dipetakan di `backend/app/core/tile_taxonomy.py` dengan atribut `code`, `suit`, `name_id`, `short_label`, dan `unicode_symbol`:

| Kategori | Kode Kelas | Jumlah |
| :--- | :--- | :---: |
| **Dots (Tong)** | `1p` – `9p` | 9 |
| **Bamboo (Suo)** | `1s` – `9s` | 9 |
| **Characters (Wan)** | `1m` – `9m` | 9 |
| **Winds** | `east`, `south`, `west`, `north` | 4 |
| **Dragons** | `red`, `green`, `white` | 3 |
| **Flowers & Seasons** | `f1`–`f4`, `s1`–`s4` | 8 |

### Alur Pemrosesan Gambar
1. **Provider Fleksibel:** Mendukung `ultralytics` (model `.pt` lokal) atau `roboflow` (`inference-sdk`) melalui variabel lingkungan `INFERENCE_PROVIDER`.
2. **Post-Processing:**
   - Filter deteksi di bawah `confidence_threshold` (default `0.45`).
   - Terapkan deduplikasi/NMS untuk mencegah kotak ganda pada satu ubin.
   - Normalisasi koordinat kotak ke `[0.0, 1.0]`.
   - Urutkan hasil deteksi dari kiri ke kanan berdasarkan titik tengah sumbu `x`.

---

## 4. Mahjong Rule & Scoring Engine (`backend/app/services/scoring.py`)

Mesin logika bersifat **deterministik** (tanpa probabilitas LLM) agar validasi aturan selalu konsisten:

1. **Pemisahan Ubin Bonus:** Ubin `Flowers` dan `Seasons` dipisahkan sebelum validasi kombinasi utama dan langsung dihitung sebagai bonus (`+1 Fan` per ubin).
2. **Validasi Jumlah Ubin:**
   - Memeriksa apakah jumlah ubin utama memenuhi syarat menang standar (14 ubin, atau hingga 18 ubin jika terdapat *Kong*).
   - Jika kurang atau berlebih, mengembalikan status terstruktur (`incomplete_hand` atau `excess_tiles`) beserta pesan ramah pemula tanpa *crash*.
3. **Solver Kombinasi (Backtracking):**
   - **Standard Hand:** Mencari dekomposisi **4 Meld** (`Chow` 3 ubin berurutan dalam suit sama, `Pung` 3 ubin identik, `Kong` 4 ubin identik) + **1 Pair** (2 ubin identik).
   - **Special Hand:** Memeriksa pola `Seven Pairs` (7 pasang ubin identik).
4. **Perhitungan Fan Pemula:**
   - *All Simples (Tanyao)*: `+1 Fan`
   - *All Pungs (Toitoi)*: `+2 Fan`
   - *Half Flush (Honitsu)*: `+3 Fan`
   - *Full Flush (Chinitsu)*: `+6 Fan`
   - *Dragon Pung/Kong*: `+1 Fan` per triplet Naga
   - *Seat/Prevailing Wind*: `+1 Fan`
   - *Seven Pairs*: `+4 Fan`
   - *Bonus Flowers/Seasons*: `+1 Fan` per ubin
   - *Basic Win (Chicken Hand)*: Minimal `+1 Fan` jika tangan valid tanpa pola khusus.

---

## 5. Kontrak API Backend

| Endpoint | Method | Fungsi |
| :--- | :--- | :--- |
| `/health` | `GET` | Pemeriksaan status layanan dan provider inferensi aktif |
| `/api/v1/detect` | `POST` | Menerima gambar (`multipart/form-data`), mengembalikan daftar `TileDetection` & `inference_ms` |
| `/api/v1/score` | `POST` | Menerima daftar kode ubin (`List[str]`), mengembalikan `ScoringResult` |
| `/api/v1/scan-and-score` | `POST` | Pipeline gabungan: gambar -> deteksi AI -> Rule & Scoring Engine |

### Contoh Respons `/api/v1/scan-and-score`

```json
{
  "inference_ms": 142.5,
  "detections": [
    {
      "code": "3s",
      "name_id": "3 Bambu",
      "short_label": "3B",
      "confidence": 0.91,
      "bbox": { "x": 0.12, "y": 0.45, "width": 0.06, "height": 0.14 }
    }
  ],
  "scoring": {
    "status": "valid_win",
    "is_winning_hand": true,
    "total_fan": 4,
    "melds": [
      { "type": "pung", "tiles": ["3s", "3s", "3s"] },
      { "type": "pair", "tiles": ["red", "red"] }
    ],
    "bonus_tiles": ["f1"],
    "fan_breakdown": [
      {
        "name": "All Pungs (Toitoi)",
        "fan": 2,
        "beginner_explanation": "Semua kombinasi utamamu terdiri dari 3 ubin kembar."
      }
    ],
    "summary_explanation": "Menang dengan 4 kombinasi dan 1 pasang! Total 4 Fan."
  }
}
```
