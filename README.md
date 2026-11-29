# VarEscape

**Platform web variant calling dan anotasi genom SARS-CoV-2.**
Unggah FASTQ, klik jalankan, baca hasilnya. Tanpa perintah CLI.

Proyek Kelompok 05 (BIFIVE) · Praktikum Pembangunan Perangkat Lunak · Program Studi Bioinformatika, FMIPA, IPB University · 2026

---

## Daftar isi

1. [Tentang VarEscape](#1-tentang-varescape)
2. [Fitur dan alur pipeline](#2-fitur-dan-alur-pipeline)
3. [Teknologi](#3-teknologi)
4. [Struktur repositori](#4-struktur-repositori)
5. [Mulai cepat](#5-mulai-cepat)
6. [Instalasi lengkap](#6-instalasi-lengkap)
7. [Menjalankan aplikasi](#7-menjalankan-aplikasi)
8. [Cara pakai](#8-cara-pakai)
9. [Parameter analisis](#9-parameter-analisis)
10. [Keluaran analisis](#10-keluaran-analisis)
11. [Ringkasan API](#11-ringkasan-api)
12. [Pengujian](#12-pengujian)
13. [Troubleshooting](#13-troubleshooting)
14. [Keterbatasan](#14-keterbatasan)
15. [Keamanan](#15-keamanan)
16. [Tim](#16-tim)

---

## 1. Tentang VarEscape

Analisis variasi genom virus biasanya butuh beberapa tool bioinformatika yang dijalankan satu per satu lewat terminal (CLI). Cara ini rawan salah ketik perintah, salah parameter, atau berkas tertukar antartahap, dan riwayat analisisnya sering tidak tercatat rapi.

VarEscape menggabungkan seluruh tahap itu dalam **satu aplikasi web**: dari validasi berkas FASTQ, quality control, alignment, variant calling, sampai anotasi mutasi. Semua parameter, log, dan hasil tersimpan sehingga analisis bisa dilacak dan diulang.

**Cakupan versi ini**

| | |
|---|---|
| Organisme | SARS-CoV-2 |
| Genom acuan | NC_045512.2 (Wuhan-Hu-1, 29.903 bp), sudah disertakan di repositori |
| Data masukan | NGS short-read, FASTQ **paired-end** (R1 dan R2) |
| Pengguna | Peneliti genomik virus, mahasiswa bioinformatika, asisten laboratorium, pembaca hasil publik |

---

## 2. Fitur dan alur pipeline

Pipeline berjalan otomatis dalam **4 stasiun** menggunakan **5 tool bioinformatika**:

| Stasiun | Kegiatan | Tool |
|---|---|---|
| 1 | Quality control dan trimming reads | fastp |
| 2 | Alignment ke genom acuan, sorting dan indexing BAM, statistik cakupan | BWA-MEM2 + SAMtools |
| 3 | Variant calling (haploid) | BCFtools |
| 4 | Filtering varian (DP, MQ, QUAL, AF) dan anotasi varian PASS | Python + SnpEff |

**Fitur utama**

- **Validasi 3 lapis** sebelum analisis:
  1. Format: ekstensi, ukuran (maks. 1 GB per berkas), dan signature gzip (di frontend)
  2. Header FASTQ dan kecocokan ID read R1/R2 (di backend)
  3. Integritas record: sekuens, separator, dan quality string (di backend)
- **Parameter Default atau Custom**: 6 parameter filtering dengan rentang yang jelas
- **Progres per stasiun**: status, log, metrik, dan interpretasi otomatis tiap stasiun
- **Hasil lengkap**: metrik QC, mapping dan cakupan, varian PASS beranotasi (gen, efek, HGVS), serta audit varian yang terfilter beserta alasannya
- **Ekspor**: PDF, ZIP, VCF, CSV, TSV, dan artefak tiap stasiun
- **Riwayat analisis** dan pembatalan run yang sedang berjalan
- **Visibilitas hasil**: PRIVATE (bawaan) atau PUBLIC untuk halaman pembaca

**Peran pengguna**

| Peran | Akses |
|---|---|
| RESEARCHER | Mengunggah data, menjalankan analisis, melihat dan mengekspor hasil miliknya |
| PUBLIC | Membaca hasil yang dibuat PUBLIC oleh peneliti |
| ADMIN | Menyetujui atau menonaktifkan akun, melihat seluruh riwayat analisis, memantau health sistem |

Akun RESEARCHER baru berstatus `PENDING_APPROVAL` dan baru bisa dipakai setelah disetujui admin (`ACTIVE`).

---

## 3. Teknologi

| Bagian | Teknologi | Fungsi |
|---|---|---|
| Frontend | React 19, Vite 8, React Router 7 | Antarmuka pengguna (port 3000) |
| Backend | Python 3.10+ (disarankan 3.12), FastAPI, SQLAlchemy, Uvicorn | REST API, validasi, menjalankan pipeline (port 8000) |
| Basis data | PostgreSQL 14+ | Menyimpan akun, data run, log, dan hasil varian (port 5432) |
| Penyimpanan berkas | Filesystem lokal (`backend_final/uploads/`) | Menyimpan FASTQ masukan dan seluruh keluaran analisis |
| Pipeline | fastp, BWA-MEM2, SAMtools, BCFtools, SnpEff (via Bioconda) | Analisis bioinformatika |
| Laporan | ReportLab | Membuat laporan PDF |
| Autentikasi | JWT (HS256), bcrypt | Login dan pembatasan akses per peran |

> **Backend wajib dijalankan di Linux** (disarankan **WSL2 Ubuntu** di Windows), karena tool bioinformatika dan beberapa paket Python (misalnya `uvloop`) tidak berjalan di Windows biasa.

---

## 4. Struktur repositori

```
kelompok-05/
├── README.md                  ← dokumen ini
├── .gitignore
├── backend_final/
│   ├── main.py                ← entry point FastAPI
│   ├── config.py              ← membaca .env
│   ├── database.py            ← koneksi PostgreSQL (variabel DB_*)
│   ├── models.py              ← skema tabel (SQLAlchemy)
│   ├── security.py            ← JWT dan hak akses
│   ├── seed_admin.py          ← membuat akun admin / mengaktifkan akun
│   ├── requirements.txt
│   ├── routers/               ← auth, analysis, public, admin
│   ├── schemas/               ← validasi request (Pydantic)
│   ├── utils/                 ← pipeline, validator FASTQ, SnpEff, laporan PDF
│   ├── reference/
│   │   └── NC_045512.2.fasta  ← genom acuan SARS-CoV-2 (29.903 bp)
│   ├── migrations/            ← SQL untuk memperbarui database lama
│   ├── docs/api.md            ← dokumentasi API lengkap
│   └── tests/                 ← pengujian pytest
└── frontend_final/
    ├── package.json
    ├── vite.config.js         ← port 3000
    ├── index.html
    └── src/
        ├── pages/             ← halaman aplikasi
        ├── components/
        ├── layouts/
        └── lib/api.js         ← semua pemanggilan API
```

---

## 5. Mulai cepat

Untuk yang **sudah** memasang semua prasyarat dan mengikuti [Instalasi lengkap](#6-instalasi-lengkap) sekali. Buka dua terminal WSL:

**Terminal 1: backend**
```bash
sudo service postgresql start
cd ~/projects/kelompok-05/backend_final
conda activate varescape-tools
source .venv/bin/activate
python -m uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

**Terminal 2: frontend**
```bash
cd ~/projects/kelompok-05/frontend_final
npm run dev
```

Buka **http://localhost:3000**.

---

## 6. Instalasi lengkap

Ikuti urutannya. Langkah 6.1 sampai 6.9 cukup dilakukan **sekali**.

### 6.1 Prasyarat

- Windows 10/11 dengan **WSL2 + Ubuntu 22.04/24.04**, atau Linux langsung
- Koneksi internet (untuk instalasi dan unduhan database SnpEff)
- Ruang disk kosong minimal beberapa kali ukuran FASTQ yang akan dianalisis (FASTQ hasil QC, BAM, VCF, dan ZIP ikut tersimpan)

Port yang dipakai: **3000** (frontend), **8000** (backend), **5432** (PostgreSQL).

### 6.2 Pasang WSL Ubuntu (khusus Windows)

Buka **PowerShell sebagai Administrator**:

```powershell
wsl --install -d Ubuntu
```

Restart bila diminta, buka aplikasi **Ubuntu**, lalu buat username dan password Linux. Pastikan versinya WSL 2:

```powershell
wsl -l -v
wsl --set-version Ubuntu 2   # hanya jika VERSION masih 1
```

> Mulai dari sini, semua perintah `bash` dijalankan di **terminal Ubuntu (WSL)**, bukan CMD atau PowerShell.

### 6.3 Paket dasar Ubuntu

```bash
sudo apt update
sudo apt install -y git curl wget ca-certificates build-essential \
  python3 python3-pip python3-venv \
  postgresql postgresql-contrib \
  openjdk-17-jre-headless unzip
python3 --version   # minimal 3.10
java -version       # dibutuhkan SnpEff
```

### 6.4 Pasang tool bioinformatika (Miniforge + Bioconda)

```bash
cd ~
wget -O Miniforge3-Linux-x86_64.sh \
  https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh
bash Miniforge3-Linux-x86_64.sh
```

Ikuti installer dan setujui inisialisasi shell. **Tutup lalu buka lagi** terminal WSL, kemudian:

```bash
conda config --set channel_priority strict
conda create -n varescape-tools -c conda-forge -c bioconda \
  fastp bwa-mem2 samtools bcftools snpeff -y
conda activate varescape-tools
```

Cek semua tool bisa ditemukan:

```bash
command -v fastp bwa-mem2 samtools bcftools snpEff
```

Kelima baris harus menampilkan path. Kalau ada yang kosong, ulangi `conda activate varescape-tools`.

### 6.5 Unduh database anotasi SnpEff

```bash
conda activate varescape-tools
snpEff download -v NC_045512.2
```

Backend juga bisa mengunduhnya otomatis saat analisis pertama (`SNPEFF_AUTO_DOWNLOAD=1`), tetapi mengunduh di awal membuat run pertama lebih cepat dan memastikan database benar-benar tersedia.

### 6.6 Clone repositori

Simpan di filesystem Linux (lebih cepat daripada di `/mnt/c` atau `/mnt/d`):

```bash
mkdir -p ~/projects && cd ~/projects
git clone https://github.com/Pembangunan-Perangkat-Lunak-BIF-IPB/kelompok-05.git
cd kelompok-05
ls   # harus ada: backend_final  frontend_final  README.md
```

Kalau sebelumnya sudah pernah clone, perbarui saja:

```bash
cd ~/projects/kelompok-05
git checkout main
git pull origin main
```

Genom acuan sudah ada di `backend_final/reference/NC_045512.2.fasta`, jadi **tidak perlu diunduh**. Indeks BWA-MEM2 dan `samtools faidx` dibuat otomatis oleh pipeline saat analisis pertama.

### 6.7 Siapkan PostgreSQL

Nyalakan layanan:

```bash
sudo service postgresql start
pg_isready -h 127.0.0.1 -p 5432   # harus: accepting connections
```

Buat user dan database (sekali saja). Ganti password contoh dengan milikmu sendiri:

```bash
sudo -u postgres psql -c "CREATE ROLE varescape_user WITH LOGIN PASSWORD 'GANTI_PASSWORD_DB';"
sudo -u postgres psql -c "CREATE DATABASE varescape_db OWNER varescape_user;"
```

Cek koneksi:

```bash
psql -h 127.0.0.1 -U varescape_user -d varescape_db -c "SELECT current_user;"
```

Tabel dibuat **otomatis** saat backend pertama kali dijalankan. Untuk database lama, lihat [Memperbarui database lama](#memperbarui-database-lama).

### 6.8 Pasang backend

```bash
cd ~/projects/kelompok-05/backend_final
conda activate varescape-tools
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

> **Urutan aktivasi penting:** aktifkan `conda` dulu, baru `.venv`. Dengan begitu Python memakai `.venv`, sementara tool bioinformatika tetap terbaca dari conda.

**Buat file `.env`** di folder `backend_final`:

```bash
nano .env
```

Isi dengan contoh berikut, lalu ganti nilai yang ditandai:

```dotenv
# Database (harus sama dengan langkah 6.7)
DB_USER=varescape_user
DB_PASSWORD=GANTI_PASSWORD_DB
DB_HOST=127.0.0.1
DB_PORT=5432
DB_NAME=varescape_db

# Autentikasi
SECRET_KEY=GANTI_DENGAN_STRING_ACAK_PANJANG
ACCESS_TOKEN_EXPIRE_MINUTES=1440

# Alamat frontend yang diizinkan (CORS)
ALLOWED_ORIGINS=http://localhost:3000,http://127.0.0.1:3000

# Pipeline
PIPELINE_THREADS=4
SNPEFF_CMD=snpEff
SNPEFF_DB=NC_045512.2
SNPEFF_AUTO_DOWNLOAD=1
```

Buat `SECRET_KEY` acak dengan:

```bash
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Variabel opsional:

| Variabel | Bawaan | Kegunaan |
|---|---|---|
| `UPLOAD_DIR` | `backend_final/uploads` | Lokasi penyimpanan berkas masukan dan hasil |
| `SNPEFF_DATADIR` | kosong | Folder database SnpEff jika disimpan di tempat lain |

> File `.env` sudah diabaikan oleh `.gitignore`. **Jangan pernah** mengunggahnya ke GitHub.

Cek SnpEff dari sisi backend:

```bash
python -m utils.snpeff --cek
```

### 6.9 Buat akun administrator

Tidak ada pendaftaran admin lewat web. Dari folder `backend_final` dengan `.venv` aktif:

```bash
python seed_admin.py --email admin@varescape.local \
  --password 'GANTI_PASSWORD_ADMIN' \
  --full-name 'Administrator VarEscape'
```

> Menjalankan ulang perintah ini dengan email yang sama akan **mengubah** peran, status, dan password akun tersebut.

### 6.10 Pasang frontend

Frontend butuh **Node.js 20.19+ atau 22.12+**. Cara termudah di WSL memakai `nvm`:

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
source ~/.bashrc
nvm install 22
node --version   # v22.x
```

Lalu pasang dependensi:

```bash
cd ~/projects/kelompok-05/frontend_final
npm ci
```

Frontend otomatis memanggil backend di `http://localhost:8000/api/v1`, jadi **tidak perlu** `.env` di frontend. Kalau backend dijalankan di alamat lain, buat `frontend_final/.env` berisi:

```dotenv
VITE_API_URL=http://alamat-backend:8000/api/v1
```

<details>
<summary>Alternatif: menjalankan frontend dari Windows (CMD/PowerShell)</summary>

Pasang Node.js 22 LTS dari https://nodejs.org, lalu:

```bat
cd \\wsl$\Ubuntu\home\<username>\projects\kelompok-05\frontend_final
npm ci
npm run dev
```

Backend tetap harus berjalan di WSL.
</details>

---

## 7. Menjalankan aplikasi

Aplikasi butuh **dua terminal yang berjalan bersamaan**.

**Terminal 1: backend (WSL)**
```bash
sudo service postgresql start
cd ~/projects/kelompok-05/backend_final
conda activate varescape-tools
source .venv/bin/activate
python -m uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

Cek di browser:

| Alamat | Hasil yang diharapkan |
|---|---|
| http://127.0.0.1:8000/api/v1/health | `{"status":"healthy","database":"connected"}` |
| http://127.0.0.1:8000/docs | Dokumentasi API interaktif (Swagger) |

**Terminal 2: frontend (WSL)**
```bash
cd ~/projects/kelompok-05/frontend_final
npm run dev
```

Buka **http://localhost:3000**.

Untuk menghentikan, tekan `Ctrl + C` di masing-masing terminal.

---

## 8. Cara pakai

### Alamat halaman

| Halaman | Alamat |
|---|---|
| Beranda | `/` |
| Login dan daftar peneliti | `/login`, `/register` |
| Login pembaca publik | `/public/login` |
| Login admin | `/admin/login` |
| Panduan | `/guide` |
| Analisis baru | `/analysis/new` |
| Riwayat | `/history` |
| Kelola akun (admin) | `/admin/accounts` |
| Health sistem (admin) | `/admin/health` |

### Alur dari awal sampai hasil

1. **Admin** login di `/admin/login` dengan akun dari langkah 6.9.
2. **Peneliti** mendaftar di `/register`. Akun berstatus *menunggu persetujuan*.
3. **Admin** membuka **Kelola Akun** dan menyetujui akun tersebut.
   (Khusus pengembangan, bisa juga lewat terminal: `python seed_admin.py --activate email@peneliti`)
4. **Peneliti** login, lalu buka **Analisis Baru**.
5. Isi **nama sampel** dan pilih **parameter** (Default atau Custom) **sebelum** memilih berkas.
6. Pilih **dua berkas FASTQ** sekaligus, dengan nama mengandung `_R1` dan `_R2` (contoh: `sampel01_R1.fastq.gz` dan `sampel01_R2.fastq.gz`). Validasi berjalan otomatis.
7. Klik **Jalankan Analisis**. Halaman **Progres** menampilkan status keempat stasiun beserta log dan metriknya. Run yang sedang berjalan bisa dibatalkan.
8. Setelah status **COMPLETED**, buka **Hasil** untuk melihat metrik, varian PASS beranotasi, dan audit varian terfilter.
9. Unduh **PDF**, **ZIP**, **VCF**, **CSV**, atau **TSV**.
10. Ubah visibilitas ke **PUBLIC** bila hasil boleh dilihat di halaman pembaca.

> **0 varian PASS bukan berarti error.** Jika tidak ada varian yang lolos filter, anotasi SnpEff berstatus *SKIPPED* tetapi run tetap *COMPLETED*. Cek audit filtering dan cakupan genom sebelum menyimpulkan.

### Data uji

Gunakan FASTQ **Illumina paired-end** dari isolat **SARS-CoV-2**. Data publik bisa diambil dari NCBI SRA:

```bash
conda activate varescape-tools
conda install -c bioconda sra-tools -y
fasterq-dump --split-files <ID_SRR_SARS-CoV-2_PAIRED>
gzip *.fastq
mv <ID>_1.fastq.gz sampel_R1.fastq.gz
mv <ID>_2.fastq.gz sampel_R2.fastq.gz
```

Ganti `<ID_SRR_...>` dengan accession run SARS-CoV-2 Illumina paired-end dari https://www.ncbi.nlm.nih.gov/sra. Data dari virus lain akan ditolak atau menghasilkan alignment yang buruk karena genom acuannya khusus SARS-CoV-2.

---

## 9. Parameter analisis

| Parameter | Arti | Bawaan | Rentang |
|---|---|---|---|
| `min_dp` | Kedalaman baca minimum di posisi varian | 10 | ≥ 1 |
| `min_mq` | Kualitas pemetaan minimum read | 30 | 0–60 |
| `min_base_quality` | Kualitas minimum satu basa | 20 | 0–60 |
| `max_depth` | Batas maksimum read per posisi | 10.000 | 100–100.000 |
| `min_qual` | Skor kepercayaan minimum varian (QUAL) | 30 | ≥ 0 |
| `min_af` | Frekuensi alel minimum | 0,20 | 0,01–1,0 |

Mode **Default** memakai nilai bawaan. Mode **Custom** memungkinkan nilai diubah dalam rentang di atas.

---

## 10. Keluaran analisis

Disimpan di `backend_final/uploads/<run_id>/`:

| Stasiun | Berkas |
|---|---|
| 1 · QC | `fastp.html`, `fastp.json`, `clean_R1.fq`, `clean_R2.fq` |
| 2 · Alignment | `aligned.bam`, `aligned.bam.bai`, `alignment.flagstat.txt`, `alignment.coverage.tsv`, `coverage_metrics.json` |
| 3 · Variant calling | `variants.vcf`, `variants.stats.txt` |
| 4 · Filter + anotasi | `variants.filtered.vcf`, `variants.ann.vcf` (hanya bila ada varian PASS) |

Ekspor tambahan lewat aplikasi: laporan **PDF**, paket **ZIP**, tabel varian **CSV/TSV**, dan **VCF** beranotasi. PDF dan ZIP hanya tersedia untuk run **COMPLETED**. Artefak stasiun yang sudah selesai tetap bisa diunduh dari halaman Progres meski run gagal di tengah.

---

## 11. Ringkasan API

Semua endpoint berawalan `/api/v1`. Dokumentasi lengkap ada di [`backend_final/docs/api.md`](backend_final/docs/api.md) dan http://127.0.0.1:8000/docs.

| Kelompok | Endpoint |
|---|---|
| Infrastruktur | `GET /health` |
| Auth | `POST /auth/register`, `POST /auth/login` |
| Analisis | `GET /analysis`, `POST /analysis/validate-headers`, `POST /analysis/upload`, `POST /analysis/{run_id}/run`, `POST /analysis/{run_id}/cancel`, `GET /analysis/{run_id}/status`, `GET /analysis/{run_id}/results`, `GET /analysis/{run_id}/filter-audit`, `GET /analysis/{run_id}/export/{format}`, `GET /analysis/{run_id}/artifacts`, `GET /analysis/{run_id}/artifacts/{artifact_id}`, `PATCH /analysis/{run_id}/visibility` |
| Publik | `GET /public/analyses`, `GET /public/analyses/{run_id}/results` |
| Admin | `GET /admin/accounts`, `PATCH /admin/accounts/{user_id}/status`, `GET /admin/analyses`, `GET /admin/health` |

---

## 12. Pengujian

### Pengujian otomatis

Dari `backend_final` dengan `.venv` aktif:

```bash
python -m pytest tests -q
```

### Pengujian manual (smoke test)

| Skenario | Hasil yang diharapkan |
|---|---|
| `GET /api/v1/health` | 200, database connected |
| Login dengan password salah | 401 |
| Registrasi peneliti | 201, status PENDING_APPROVAL |
| Akses analisis sebelum disetujui | 403 |
| Admin menyetujui akun | Status menjadi ACTIVE |
| Unggah berkas bukan FASTQ atau rusak | Ditolak dengan pesan validasi |
| Unggah FASTQ R1+R2 valid | 201, run PENDING |
| Jalankan analisis | Status RUNNING, lalu COMPLETED |
| Batalkan run yang berjalan | Status CANCELLED |
| Akun lain membuka hasil PRIVATE | 403 |
| Pembaca membuka hasil PUBLIC | Berhasil |
| Admin menonaktifkan akun | Status SUSPENDED, login berikutnya ditolak |

---

## 13. Troubleshooting

| Gejala | Penyebab dan solusi |
|---|---|
| `localhost:3000` tidak terbuka | Frontend belum jalan. Jalankan `npm run dev` di `frontend_final`. |
| Halaman terbuka tapi login/data gagal | Backend belum jalan atau error. Cek terminal backend dan `/api/v1/health`. |
| `Tool tidak ditemukan di PATH: fastp, ...` | Jalankan `conda activate varescape-tools` **sebelum** `source .venv/bin/activate` dan Uvicorn. |
| `ModuleNotFoundError` | `.venv` belum aktif atau dependensi belum terpasang. Jalankan `pip install -r requirements.txt`. |
| `connection refused` ke PostgreSQL | Jalankan `sudo service postgresql start`, cek `pg_isready`. |
| `password authentication failed` | `DB_USER`/`DB_PASSWORD` di `.env` tidak sama dengan langkah 6.7. |
| Peringatan `DB_PASSWORD belum diisi` | File `.env` tidak ada di `backend_final` atau namanya salah (harus `.env`, bukan `.env.txt`). |
| CORS error di browser | `ALLOWED_ORIGINS` harus memuat `http://localhost:3000`. Restart backend setelah mengubah `.env`. |
| `npm ci` gagal / versi Node | Pastikan Node ≥ 20.19 atau ≥ 22.12. Hapus `node_modules` lalu ulangi `npm ci`. |
| `invalid input value for enum ... SUSPENDED/CANCELLED` | Database lama. Lihat bagian di bawah. |
| SnpEff database tidak ditemukan | Jalankan `snpEff download -v NC_045512.2`. Cek `SNPEFF_DB` di `.env`. |
| Anotasi SKIPPED / 0 varian PASS | Bukan error teknis. Periksa audit filtering dan cakupan, atau coba mode Custom. |
| `403` di halaman admin | Akun yang dipakai bukan ADMIN berstatus ACTIVE. |
| Data dari laptop teman tidak muncul | Setiap laptop punya database lokal sendiri. Buat akun dan run baru. |

### Memperbarui database lama

`create_all()` hanya membuat tabel baru dan **tidak** memperbarui enum yang sudah ada. Jika database dibuat dengan versi lama, jalankan sekali di `psql`:

```bash
psql -h 127.0.0.1 -U varescape_user -d varescape_db
```

```sql
ALTER TYPE runstatus ADD VALUE IF NOT EXISTS 'CANCELLED';
ALTER TYPE userstatus ADD VALUE IF NOT EXISTS 'SUSPENDED';
```

Cara paling bersih untuk pengujian: hapus lalu buat ulang database (**semua data hilang**):

```bash
sudo -u postgres psql -c "DROP DATABASE varescape_db;"
sudo -u postgres psql -c "CREATE DATABASE varescape_db OWNER varescape_user;"
```

---

## 14. Keterbatasan

- **Hanya SARS-CoV-2.** Pipeline memakai satu genom acuan (NC_045512.2) dan database SnpEff yang sesuai. Virus lain membutuhkan genom acuan dan database anotasi baru.
- **Hanya FASTQ paired-end.** Unggahan wajib berisi R1 dan R2.
- **Belum ada analisis immune escape.** Versi empat stasiun ini tidak memuat tahap IEDB, Grantham, atau pemetaan immune escape.
- **Belum ada primer trimming khusus amplicon.** Data amplicon (misalnya ARTIC) perlu dicatat sebagai batasan metode.
- **Eksekusi lokal.** Pipeline berjalan sebagai *background task* FastAPI di satu mesin, belum memakai antrean tugas atau server terpisah. Berkas disimpan di filesystem lokal.
- **Reset password admin belum tersedia** (endpoint mengembalikan HTTP 501).
- **COMPLETED bukan validasi biologis.** Hasil perlu dibandingkan dengan workflow lain (misalnya Galaxy) atau diperiksa di IGV sebelum dipakai untuk klaim ilmiah.

---

## 15. Keamanan

- Jangan unggah `.env`, password, token, dump database, atau data FASTQ privat ke GitHub.
- Gunakan `SECRET_KEY` acak. Tanpa `SECRET_KEY`, backend memakai kunci development yang **tidak aman**.
- Status ACTIVE dan kepemilikan run diperiksa di backend, bukan hanya di tampilan.
- Hasil PRIVATE hanya bisa diakses pemiliknya, sedangkan hasil PUBLIC bisa dibaca siapa pun.

---

## 16. Tim

**Kelompok 05 · BIFIVE**

| Nama | NIM | Peran |
|---|---|---|
| Candra Rizky Puspaning Kardhian | G0401241023 | Project Manager |
| Talitha Yumna Akbariani | G0401241002 | |
| Afifah Dinah Zhafirah | G0401241011 | |
| Raihan Arionanda N. | G0401241033 | |
| Guruh Wahyu Sinatra | G0401241062 | |

**Mata kuliah:** Praktikum Pembangunan Perangkat Lunak, Program Studi Bioinformatika, FMIPA, IPB University
**Dosen penanggung jawab:** Prof. Dr.Eng. Wisnu Ananta Kusuma, S.T., M.T.
**Asisten praktikum:** Said Thaufik Rizaldi, S.Kom., M.Kom.; Gilland Fausta Putra Achyar, S.Mat., M.Kom.
