# VarEscape

**Platform web untuk variant calling dan anotasi genom SARS-CoV-2.**
Pengguna cukup mengunggah berkas FASTQ, menjalankan analisis, dan membaca hasilnya tanpa perlu menjalankan perintah CLI.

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
8. [Cara penggunaan](#8-cara-penggunaan)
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

Analisis variasi genom virus umumnya memerlukan beberapa tool bioinformatika yang dijalankan secara terpisah melalui antarmuka baris perintah (CLI). Cara tersebut rentan terhadap kesalahan penulisan perintah, pemilihan parameter, maupun pengelolaan berkas antartahap, serta menyulitkan pencatatan riwayat analisis secara konsisten.

VarEscape mengintegrasikan seluruh tahapan tersebut ke dalam **satu aplikasi web**, mulai dari validasi berkas FASTQ, quality control, alignment, variant calling, hingga anotasi mutasi. Seluruh parameter, log, dan hasil analisis disimpan sehingga analisis dapat ditelusuri dan direproduksi.

**Cakupan versi ini**

| | |
|---|---|
| Organisme | SARS-CoV-2 |
| Genom acuan | NC_045512.2 (Wuhan-Hu-1, 29.903 bp), telah disertakan dalam repositori |
| Data masukan | NGS short-read, FASTQ **paired-end** (R1 dan R2) |
| Pengguna | Peneliti genomik virus, mahasiswa bioinformatika, asisten laboratorium, pembaca hasil publik |

---

## 2. Fitur dan alur pipeline

Pipeline berjalan secara otomatis dalam **4 stasiun** menggunakan **5 tool bioinformatika**:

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
- **Parameter Default atau Custom**: enam parameter filtering dengan rentang nilai yang ditentukan
- **Pemantauan per stasiun**: status, log, metrik, dan interpretasi otomatis pada setiap stasiun
- **Hasil analisis**: metrik QC, mapping dan cakupan, varian PASS beranotasi (gen, efek, HGVS), serta audit varian yang tersaring beserta alasannya
- **Ekspor**: PDF, ZIP, VCF, CSV, TSV, dan artefak setiap stasiun
- **Riwayat analisis** dan pembatalan analisis yang sedang berjalan
- **Visibilitas hasil**: PRIVATE (bawaan) atau PUBLIC untuk ditampilkan pada halaman pembaca

**Peran pengguna**

| Peran | Akses |
|---|---|
| RESEARCHER | Mengunggah data, menjalankan analisis, serta melihat dan mengekspor hasil analisis miliknya |
| PUBLIC | Membaca hasil analisis yang ditetapkan PUBLIC oleh peneliti |
| ADMIN | Menyetujui atau menonaktifkan akun, melihat seluruh riwayat analisis, dan memantau kondisi sistem |

Akun RESEARCHER yang baru didaftarkan berstatus `PENDING_APPROVAL` dan dapat digunakan setelah disetujui oleh admin (`ACTIVE`).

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

> **Backend wajib dijalankan pada Linux** (disarankan **WSL2 Ubuntu** pada Windows) karena tool bioinformatika dan beberapa paket Python (misalnya `uvloop`) tidak dapat berjalan langsung pada Windows.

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

Bagian ini ditujukan bagi pengguna yang **telah** menyelesaikan [Instalasi lengkap](#6-instalasi-lengkap). Pengguna cukup membuka dua terminal WSL, lalu menjalankan perintah berikut.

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

Pengguna perlu mengikuti langkah-langkah berikut secara berurutan. Langkah 6.1 hingga 6.10 cukup dilakukan **satu kali**.

### 6.1 Prasyarat

- Windows 10/11 dengan **WSL2 + Ubuntu 22.04/24.04**, atau sistem operasi Linux
- Koneksi internet untuk instalasi dan pengunduhan database SnpEff
- Ruang penyimpanan kosong sebesar beberapa kali ukuran berkas FASTQ yang akan dianalisis, karena FASTQ hasil QC, BAM, VCF, dan ZIP turut disimpan

Port yang digunakan: **3000** (frontend), **8000** (backend), **5432** (PostgreSQL).

### 6.2 Pasang WSL Ubuntu (khusus Windows)

Buka **PowerShell sebagai Administrator**:

```powershell
wsl --install -d Ubuntu
```

Mulai ulang komputer apabila diminta, buka aplikasi **Ubuntu**, lalu buat nama pengguna (username) dan kata sandi Linux. Pastikan versi yang digunakan adalah WSL 2:

```powershell
wsl -l -v
wsl --set-version Ubuntu 2   # hanya apabila VERSION masih 1
```

> Selanjutnya, seluruh perintah `bash` dijalankan pada **terminal Ubuntu (WSL)**, bukan pada CMD atau PowerShell.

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

Ikuti petunjuk installer dan setujui inisialisasi shell. **Tutup dan buka kembali** terminal WSL, kemudian jalankan:

```bash
conda config --set channel_priority strict
conda create -n varescape-tools -c conda-forge -c bioconda \
  fastp bwa-mem2 samtools bcftools snpeff -y
conda activate varescape-tools
```

Pastikan seluruh tool dapat ditemukan:

```bash
command -v fastp bwa-mem2 samtools bcftools snpEff
```

Kelima baris keluaran harus menampilkan path. Apabila terdapat baris yang kosong, jalankan kembali `conda activate varescape-tools`.

### 6.5 Unduh database anotasi SnpEff

```bash
conda activate varescape-tools
snpEff download -v NC_045512.2
```

Backend juga dapat mengunduh database tersebut secara otomatis pada analisis pertama (`SNPEFF_AUTO_DOWNLOAD=1`). Namun, pengunduhan di awal disarankan agar analisis pertama berjalan lebih cepat dan ketersediaan database dapat dipastikan.

### 6.6 Clone repositori

Simpan repositori pada filesystem Linux karena aksesnya lebih cepat dibandingkan `/mnt/c` atau `/mnt/d`:

```bash
mkdir -p ~/projects && cd ~/projects
git clone https://github.com/Pembangunan-Perangkat-Lunak-BIF-IPB/kelompok-05.git
cd kelompok-05
ls   # harus ada: backend_final  frontend_final  README.md
```

Apabila repositori telah di-clone sebelumnya, perbarui dengan perintah berikut:

```bash
cd ~/projects/kelompok-05
git checkout main
git pull origin main
```

Genom acuan telah tersedia pada `backend_final/reference/NC_045512.2.fasta` sehingga **tidak perlu diunduh**. Indeks BWA-MEM2 dan `samtools faidx` dibuat secara otomatis oleh pipeline pada analisis pertama.

### 6.7 Siapkan PostgreSQL

Aktifkan layanan PostgreSQL:

```bash
sudo service postgresql start
pg_isready -h 127.0.0.1 -p 5432   # harus: accepting connections
```

Buat role dan database PostgreSQL (cukup satu kali). Pengguna perlu mengganti kata sandi contoh dengan kata sandi milik pengguna sendiri:

```bash
sudo -u postgres psql -c "CREATE ROLE varescape_user WITH LOGIN PASSWORD 'GANTI_PASSWORD_DB';"
sudo -u postgres psql -c "CREATE DATABASE varescape_db OWNER varescape_user;"
```

Periksa koneksi:

```bash
psql -h 127.0.0.1 -U varescape_user -d varescape_db -c "SELECT current_user;"
```

Tabel dibuat **secara otomatis** ketika backend pertama kali dijalankan. Untuk database versi lama, lihat [Memperbarui database lama](#memperbarui-database-lama).

### 6.8 Pasang backend

```bash
cd ~/projects/kelompok-05/backend_final
conda activate varescape-tools
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

> **Urutan aktivasi perlu diperhatikan:** aktifkan `conda` terlebih dahulu, kemudian `.venv`. Dengan urutan ini, Python yang digunakan berasal dari `.venv`, sedangkan tool bioinformatika tetap dapat diakses dari conda.

**Buat berkas `.env`** pada folder `backend_final`:

```bash
nano .env
```

Pengguna mengisi berkas tersebut sesuai contoh berikut, lalu menyesuaikan nilai yang ditandai:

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

`SECRET_KEY` acak dapat dibuat dengan perintah:

```bash
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Variabel opsional:

| Variabel | Bawaan | Kegunaan |
|---|---|---|
| `UPLOAD_DIR` | `backend_final/uploads` | Lokasi penyimpanan berkas masukan dan hasil |
| `SNPEFF_DATADIR` | kosong | Folder database SnpEff apabila disimpan di lokasi lain |

> Berkas `.env` telah dikecualikan melalui `.gitignore`. **Jangan** mengunggah berkas tersebut ke GitHub.

Periksa konfigurasi SnpEff dari sisi backend:

```bash
python -m utils.snpeff --cek
```

### 6.9 Buat akun administrator

Akun admin tidak dapat didaftarkan melalui aplikasi web. Jalankan perintah berikut dari folder `backend_final` dengan `.venv` dalam keadaan aktif:

```bash
python seed_admin.py --email admin@varescape.local \
  --password 'GANTI_PASSWORD_ADMIN' \
  --full-name 'Administrator VarEscape'
```

> Menjalankan kembali perintah ini dengan email yang sama akan **mengubah** peran, status, dan kata sandi akun tersebut.

### 6.10 Pasang frontend

Frontend memerlukan **Node.js 20.19+ atau 22.12+**. Node.js dapat dipasang pada WSL menggunakan `nvm`:

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
source ~/.bashrc
nvm install 22
node --version   # v22.x
```

Kemudian, pasang dependensi frontend:

```bash
cd ~/projects/kelompok-05/frontend_final
npm ci
```

Secara bawaan, frontend terhubung ke backend pada `http://localhost:8000/api/v1` sehingga berkas `.env` pada frontend **tidak diperlukan**. Apabila backend dijalankan pada alamat lain, buat berkas `frontend_final/.env` dengan isi berikut:

```dotenv
VITE_API_URL=http://alamat-backend:8000/api/v1
```

<details>
<summary>Alternatif: menjalankan frontend melalui Windows (CMD/PowerShell)</summary>

Pasang Node.js 22 LTS dari https://nodejs.org, kemudian jalankan:

```bat
cd \\wsl$\Ubuntu\home\<username>\projects\kelompok-05\frontend_final
npm ci
npm run dev
```

Backend tetap harus dijalankan pada WSL.
</details>

---

## 7. Menjalankan aplikasi

Aplikasi memerlukan **dua terminal yang berjalan secara bersamaan**.

**Terminal 1: backend (WSL)**
```bash
sudo service postgresql start
cd ~/projects/kelompok-05/backend_final
conda activate varescape-tools
source .venv/bin/activate
python -m uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

Periksa melalui browser:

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

Untuk menghentikan aplikasi, tekan `Ctrl + C` pada masing-masing terminal.

---

## 8. Cara penggunaan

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

### Alur penggunaan

1. **Admin** masuk melalui `/admin/login` menggunakan akun yang dibuat pada langkah 6.9.
2. **Peneliti** mendaftar melalui `/register`. Akun yang baru dibuat berstatus *menunggu persetujuan*.
3. **Admin** membuka halaman **Kelola Akun** dan menyetujui akun tersebut.
   (Untuk keperluan pengembangan, aktivasi juga dapat dilakukan melalui terminal: `python seed_admin.py --activate email@peneliti`)
4. **Peneliti** masuk ke aplikasi, kemudian membuka halaman **Analisis Baru**.
5. Isi **nama sampel** dan tentukan **parameter** (Default atau Custom) **sebelum** memilih berkas.
6. Pilih **dua berkas FASTQ** sekaligus dengan nama yang mengandung `_R1` dan `_R2` (contoh: `sampel01_R1.fastq.gz` dan `sampel01_R2.fastq.gz`). Validasi berjalan secara otomatis.
7. Klik **Jalankan Analisis**. Halaman **Progres** menampilkan status keempat stasiun beserta log dan metriknya. Analisis yang sedang berjalan dapat dibatalkan.
8. Setelah status menjadi **COMPLETED**, buka halaman **Hasil** untuk melihat metrik, varian PASS beranotasi, dan audit varian yang tersaring.
9. Unduh hasil dalam format **PDF**, **ZIP**, **VCF**, **CSV**, atau **TSV**.
10. Ubah visibilitas menjadi **PUBLIC** apabila hasil analisis boleh ditampilkan pada halaman pembaca.

> **Hasil 0 varian PASS tidak selalu menandakan kesalahan.** Apabila tidak ada varian yang lolos filter, anotasi SnpEff berstatus *SKIPPED*, tetapi analisis tetap berstatus *COMPLETED*. Periksa audit filtering dan cakupan genom sebelum menarik kesimpulan.

### Data uji

Pengguna dapat menggunakan berkas FASTQ **Illumina paired-end** dari isolat **SARS-CoV-2**. Data publik dapat diperoleh dari NCBI SRA:

```bash
conda activate varescape-tools
conda install -c bioconda sra-tools -y
fasterq-dump --split-files <ID_SRR_SARS-CoV-2_PAIRED>
gzip *.fastq
mv <ID>_1.fastq.gz sampel_R1.fastq.gz
mv <ID>_2.fastq.gz sampel_R2.fastq.gz
```

Ganti `<ID_SRR_...>` dengan nomor aksesi run SARS-CoV-2 Illumina paired-end dari https://www.ncbi.nlm.nih.gov/sra. Data dari virus lain akan menghasilkan alignment yang buruk karena genom acuan yang digunakan khusus untuk SARS-CoV-2.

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

Mode **Default** menggunakan nilai bawaan, sedangkan mode **Custom** memungkinkan nilai diubah dalam rentang di atas.

---

## 10. Keluaran analisis

Seluruh keluaran disimpan pada `backend_final/uploads/<run_id>/`:

| Stasiun | Berkas |
|---|---|
| 1 · QC | `fastp.html`, `fastp.json`, `clean_R1.fq`, `clean_R2.fq` |
| 2 · Alignment | `aligned.bam`, `aligned.bam.bai`, `alignment.flagstat.txt`, `alignment.coverage.tsv`, `coverage_metrics.json` |
| 3 · Variant calling | `variants.vcf`, `variants.stats.txt` |
| 4 · Filter + anotasi | `variants.filtered.vcf`, `variants.ann.vcf` (hanya bila ada varian PASS) |

Aplikasi juga menyediakan ekspor berupa laporan **PDF**, paket **ZIP**, tabel varian **CSV/TSV**, dan **VCF** beranotasi. PDF dan ZIP hanya tersedia untuk analisis berstatus **COMPLETED**. Artefak dari stasiun yang telah selesai tetap dapat diunduh melalui halaman Progres walaupun analisis gagal di tengah proses.

---

## 11. Ringkasan API

Seluruh endpoint diawali dengan `/api/v1`. Dokumentasi lengkap tersedia pada [`backend_final/docs/api.md`](backend_final/docs/api.md) dan http://127.0.0.1:8000/docs.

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

Jalankan dari folder `backend_final` dengan `.venv` dalam keadaan aktif:

```bash
python -m pytest tests -q
```

### Pengujian manual (smoke test)

| Skenario | Hasil yang diharapkan |
|---|---|
| `GET /api/v1/health` | 200, database connected |
| Login dengan kata sandi salah | 401 |
| Registrasi peneliti | 201, status PENDING_APPROVAL |
| Akses analisis sebelum disetujui | 403 |
| Admin menyetujui akun | Status berubah menjadi ACTIVE |
| Unggah berkas bukan FASTQ atau rusak | Ditolak dengan pesan validasi |
| Unggah FASTQ R1+R2 valid | 201, run PENDING |
| Menjalankan analisis | Status RUNNING, kemudian COMPLETED |
| Membatalkan analisis yang berjalan | Status CANCELLED |
| Akun lain membuka hasil PRIVATE | 403 |
| Pembaca membuka hasil PUBLIC | Berhasil ditampilkan |
| Admin menonaktifkan akun | Status SUSPENDED, login berikutnya ditolak |

---

## 13. Troubleshooting

| Gejala | Penyebab dan solusi |
|---|---|
| `localhost:3000` tidak dapat dibuka | Frontend belum berjalan. Jalankan `npm run dev` pada `frontend_final`. |
| Halaman terbuka, tetapi login atau pemuatan data gagal | Backend belum berjalan atau mengalami galat. Periksa terminal backend dan `/api/v1/health`. |
| `Tool tidak ditemukan di PATH: fastp, ...` | Jalankan `conda activate varescape-tools` **sebelum** `source .venv/bin/activate` dan Uvicorn. |
| `ModuleNotFoundError` | `.venv` belum aktif atau dependensi belum terpasang. Jalankan `pip install -r requirements.txt`. |
| `connection refused` ke PostgreSQL | Jalankan `sudo service postgresql start`, lalu periksa dengan `pg_isready`. |
| `password authentication failed` | `DB_USER`/`DB_PASSWORD` pada `.env` tidak sesuai dengan langkah 6.7. |
| Peringatan `DB_PASSWORD belum diisi` | Berkas `.env` tidak ditemukan pada `backend_final` atau namanya keliru (harus `.env`, bukan `.env.txt`). |
| CORS error pada browser | `ALLOWED_ORIGINS` harus memuat `http://localhost:3000`. Mulai ulang backend setelah mengubah `.env`. |
| `npm ci` gagal atau versi Node tidak sesuai | Pastikan versi Node ≥ 20.19 atau ≥ 22.12. Hapus `node_modules`, lalu jalankan kembali `npm ci`. |
| `invalid input value for enum ... SUSPENDED/CANCELLED` | Database masih menggunakan skema lama. Lihat bagian di bawah. |
| Database SnpEff tidak ditemukan | Jalankan `snpEff download -v NC_045512.2` dan periksa `SNPEFF_DB` pada `.env`. |
| Anotasi SKIPPED atau 0 varian PASS | Bukan galat teknis. Periksa audit filtering dan cakupan, atau gunakan mode Custom. |
| `403` pada halaman admin | Akun yang digunakan bukan ADMIN berstatus ACTIVE. |
| Data dari perangkat lain tidak muncul | Setiap perangkat memiliki database lokal masing-masing. Buat akun dan analisis baru. |

### Memperbarui database lama

`create_all()` hanya membuat tabel baru dan **tidak** memperbarui enum yang sudah ada. Apabila database dibuat menggunakan versi lama, jalankan perintah berikut satu kali pada `psql`:

```bash
psql -h 127.0.0.1 -U varescape_user -d varescape_db
```

```sql
ALTER TYPE runstatus ADD VALUE IF NOT EXISTS 'CANCELLED';
ALTER TYPE userstatus ADD VALUE IF NOT EXISTS 'SUSPENDED';
```

Untuk keperluan pengujian, pengguna juga dapat menghapus dan membuat ulang database (**seluruh data akan terhapus**):

```bash
sudo -u postgres psql -c "DROP DATABASE varescape_db;"
sudo -u postgres psql -c "CREATE DATABASE varescape_db OWNER varescape_user;"
```

---

## 14. Keterbatasan

- **Hanya mendukung SARS-CoV-2.** Pipeline menggunakan satu genom acuan (NC_045512.2) beserta database SnpEff yang sesuai. Analisis virus lain memerlukan genom acuan dan database anotasi tersendiri.
- **Hanya mendukung FASTQ paired-end.** Unggahan wajib terdiri atas berkas R1 dan R2.
- **Belum mencakup analisis immune escape.** Versi empat stasiun ini tidak memuat tahap IEDB, Grantham, maupun pemetaan immune escape.
- **Belum mendukung primer trimming khusus amplicon.** Penggunaan data amplicon (misalnya ARTIC) perlu dicatat sebagai keterbatasan metode.
- **Eksekusi lokal.** Pipeline berjalan sebagai *background task* FastAPI pada satu mesin dan belum menggunakan antrean tugas atau server terpisah. Berkas disimpan pada filesystem lokal.
- **Reset password admin belum tersedia** (endpoint mengembalikan HTTP 501).
- **Status COMPLETED bukan validasi biologis.** Hasil analisis perlu dibandingkan dengan workflow lain (misalnya Galaxy) atau diperiksa menggunakan IGV sebelum digunakan sebagai dasar klaim ilmiah.

---

## 15. Keamanan

- Jangan mengunggah `.env`, kata sandi, token, dump database, atau data FASTQ privat ke GitHub.
- Gunakan `SECRET_KEY` acak. Tanpa `SECRET_KEY`, backend menggunakan kunci development yang **tidak aman**.
- Status ACTIVE dan kepemilikan analisis diperiksa pada backend, tidak hanya pada antarmuka.
- Hasil PRIVATE hanya dapat diakses oleh pemiliknya, sedangkan hasil PUBLIC dapat dibaca oleh siapa pun.

---

## 16. Tim

**Kelompok 05 · BIFIVE**

| Nama | NIM | Peran |
|---|---|---|
| Candra Rizky Puspaning Kardhian | G0401241023 | Project Manager |
| Talitha Yumna Akbariani | G0401241002 | System Analyst |
| Afifah Dinah Zhafirah | G0401241011 | Backend Developer |
| Raihan Arionanda N. | G0401241033 | Frontend Developer |
| Guruh Wahyu Sinatra | G0401241062 | Tester |

