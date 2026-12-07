# MahjongCamp: AR Scan-to-Score

> **"Skor AR instan bebas cemas bagi pemula."**

**MahjongCamp** adalah prototipe aplikasi mobile berbasis Computer Vision dan Augmented Reality (AR) yang membantu pemain mahjong pemula (segmen sosial perkotaan usia 25–40 tahun) memindai susunan ubin di atas meja secara *real-time*, memvalidasi keabsahan kombinasi, dan menghitung skor (*fan*/poin) secara otomatis lengkap dengan penjelasan visual yang mudah dipahami.

---

## Masalah & Solusi

- **Masalah Utama:** Pemain pemula sering merasa terintimidasi dan kewalahan oleh banyaknya jenis ubin, aturan kombinasi (*Chow*, *Pung*, *Kong*, *Pair*), serta cara menghitung *fan/fu*, sehingga alur permainan terhenti dan menurunkan minat bermain.
- **Solusi MVP:** Arahkan kamera ponsel ke susunan ubin mahjong di atas meja. Aplikasi mendeteksi setiap ubin, menampilkan *bounding box* AR kontras tinggi, mengelompokkan kombinasi yang valid, dan menyajikan rincian skor instan dalam hitungan detik.

---

## Fitur Utama MVP

1. **AR Camera Scan & Real-Time Overlay**
   - Pemindaian kamera langsung dengan *bounding box* AR menggunakan `CustomPainter` dan label kode ubin berlatar gelap kontras tinggi.
2. **Deteksi Ubin Berbasis AI (42 Kelas Ubin)**
   - Mengenali Dots (`1p–9p`), Bamboo (`1s–9s`), Characters (`1m–9m`), Winds (`east`, `south`, `west`, `north`), Dragons (`red`, `green`, `white`), serta Flowers & Seasons (`f1–f4`, `s1–s4`).
3. **Rule & Scoring Engine Deterministik**
   - Memvalidasi tangan menang (4 kombinasi + 1 pasang atau *Seven Pairs*), memisahkan ubin bunga bonus, menghitung total *Fan*, dan menghasilkan penjelasan ramah pemula dalam Bahasa Indonesia.
4. **Panduan Visual Pemula (*Cheat-Sheet*)**
   - Referensi interaktif untuk mengenal jenis ubin, pola kombinasi, dan daftar *Fan* yang paling mudah diraih pemula.
5. **Mode Demo Stabil (*Gallery Fallback*)**
   - Fitur pilih foto dari galeri perangkat untuk menguji dan mendemonstrasikan pipeline AI -> Skor -> AR Overlay secara stabil saat sesi *pitching*.

---

## Tech Stack

| Lapisan | Teknologi |
| :--- | :--- |
| **Mobile Frontend & AR** | Flutter (Dart), `camera`, `image_picker`, `CustomPainter`, `flutter_riverpod`, `google_fonts` (`Inter`) |
| **Computer Vision** | Ultralytics YOLO (YOLOv8 / YOLO11) & Roboflow Inference SDK |
| **Backend API & Rule Engine** | Python, FastAPI, Pydantic, Pillow, NumPy, Pytest |
| **On-Device Readiness** | Abstraksi `InferenceRepository` dengan dukungan ekspor `.tflite` (`tflite_flutter`) |

---

## Rencana Struktur Monorepo

```text
mahjongcamp/
├── README.md
├── ARSITEKTUR.md
├── AGENT.md
├── .gitignore
├── mobile/                         # Aplikasi Flutter
│   ├── pubspec.yaml
│   ├── assets/
│   │   ├── images/
│   │   └── models/                 # Model .tflite (opsional on-device)
│   ├── lib/
│   │   ├── main.dart
│   │   ├── core/
│   │   │   ├── theme/              # Dark mode clean-tech & font Inter
│   │   │   ├── models/             # Kontrak data Dart
│   │   │   └── services/           # InferenceRepository & HTTP client
│   │   └── features/
│   │       ├── scanner/            # Kamera & AR CustomPainter
│   │       ├── scoring/            # Modal rincian skor
│   │       └── cheat_sheet/        # Panduan visual pemula
│   └── test/
└── backend/                        # Layanan AI & Rule Engine (FastAPI)
    ├── requirements.txt
    ├── scripts/
    │   └── train_and_export.py     # Pelatihan & ekspor YOLO (.pt / .tflite)
    ├── app/
    │   ├── main.py
    │   ├── core/                   # Konfigurasi & taksonomi 42 ubin
    │   ├── models/                 # Skema Pydantic
    │   ├── api/                    # Endpoint REST
    │   └── services/               # MahjongDetectorService & ScoringEngine
    └── tests/
```

---

## Panduan Memulai (Setelah Fase Setup)

### 1. Menjalankan Backend FastAPI

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### 2. Menjalankan Aplikasi Flutter

```bash
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<IP_LAPTOP_ANDA>:8000
```

### 3. Menjalankan Pengujian

```bash
# Backend unit tests
cd backend && pytest -v

# Flutter static analysis & widget tests
cd mobile && flutter analyze && flutter test
```

---

## Dokumen Terkait

- **[ARSITEKTUR.md](https://www.google.com/search?q=.%2FARSITEKTUR.md)** — Detail alur data, kontrak API, skema model, dan desain Rule Engine.
- **[AGENT.md](https://www.google.com/search?q=.%2FAGENT.md)** — Aturan teknis, standar UI/UX, dan protokol verifikasi wajib bagi AI Coding Agent.
