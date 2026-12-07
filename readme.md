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
   - Pemindaian kamera langsung dengan *bounding box* AR menggunakan `CustomPainter`, aksen sudut HUD clean-tech, dan label kode ubin berlatar gelap kontras tinggi.
2. **Auto-Scan Mode & Real-Time Inference**
   - Mode pemindaian otomatis tiap 2 detik dengan *in-flight request lock* untuk pengalaman hands-free di atas meja.
3. **Deteksi Ubin Berbasis AI (42 Kelas Ubin)**
   - Mengenali Dots (`1p–9p`), Bamboo (`1s–9s`), Characters (`1m–9m`), Winds (`east`, `south`, `west`, `north`), Dragons (`red`, `green`, `white`), serta Flowers & Seasons (`f1–f4`, `s1–s4`).
4. **Rule & Scoring Engine Deterministik**
   - Memvalidasi tangan menang (4 kombinasi + 1 pasang atau *Seven Pairs*, mendukung *Kong* 14–18 ubin), memisahkan ubin bunga bonus, menghitung total *Fan*, dan menghasilkan penjelasan ramah pemula dalam Bahasa Indonesia.
5. **Panduan Visual Pemula (*Cheat-Sheet*)**
   - Referensi interaktif dengan filter chip (`Semua`, `Mengenal Ubin`, `Pola Kombinasi`, `Poin Pemula`) serta simbol Unicode ubin asli (`🀙`, `🀐`, `🀇`, `🀀`, `🀄`).
6. **Mode Demo Pitching Stabil (*Gallery Fallback & Quick Server Config*)**
   - Fitur pilih foto dari galeri perangkat dan dialog cepat pengaturan IP/URL server (`Icons.settings` di AppBar) untuk demonstrasi bebas cemas saat sesi *pitching*.

---

## Tech Stack

| Lapisan | Teknologi |
| :--- | :--- |
| **Mobile Frontend & AR** | Flutter (Dart), `camera`, `image_picker`, `CustomPainter`, `flutter_riverpod`, `google_fonts` (`Inter`) |
| **Computer Vision** | Ultralytics YOLO (YOLOv8 / YOLO11) & Roboflow Inference SDK |
| **Backend API & Rule Engine** | Python, FastAPI, Pydantic, Pillow, NumPy, Pytest |
| **On-Device Readiness** | Abstraksi `InferenceRepository` dengan skrip ekspor `.tflite` (`tflite_flutter`) |

---

## Panduan Memulai & Panduan Demo Pitching

### 1. Menjalankan Backend FastAPI

```bash
cd backend
python -m venv .venv
# Windows: .venv\Scripts\activate | macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### 2. Panduan Menjalankan Demo Pitching (Mobile App)

#### Cara A: Mengubah URL Server Langsung di Dalam Aplikasi (Rekomendasi Demo)
1. Jalankan aplikasi Flutter pada perangkat/emulator:
   ```bash
   cd mobile
   flutter pub get
   flutter run
   ```
2. Ketuk ikon **Pengaturan (⚙️)** di pojok kanan atas `ScannerScreen`.
3. Masukkan IP Laptop Anda (mis. `http://192.168.1.100:8000`) atau URL ngrok/tunnel Anda, lalu ketuk **Simpan**.

#### Cara B: Menggunakan Build Parameter (`--dart-define`)
```bash
cd mobile
flutter run --dart-define=API_BASE_URL=http://<IP_LAPTOP_ANDA>:8000
```

#### Cara C: Mode Demo Galeri (*Pitching Fallback*)
Jika koneksi kamera atau jaringan terbatas saat presentasi:
1. Ketuk ikon **Galeri (🖼️)** di AppBar `ScannerScreen`.
2. Pilih foto susunan ubin Mahjong dari galeri ponsel.
3. Aplikasi akan langsung memproses foto, menampilkan *bounding box* AR overlay, banner **MENANG!**, serta modal rincian skor visual.

---

## Jalankan Seluruh Pengujian (Verification)

```bash
# Backend Pytest Unit Tests
cd backend
.venv\Scripts\pytest -v tests/

# Flutter Static Analysis & Widget / Integration Tests
cd mobile
flutter analyze
flutter test
```
