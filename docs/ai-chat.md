# Backend Asisten AI JASAKU

Backend ini melayani konsultasi customer tentang servis AC/gadget dan pemilihan layanan.
Percakapan membutuhkan token Sanctum dan role customer.

## Konfigurasi server

Isi variabel di .env Laravel. Simpan kredensial hanya di server.

```dotenv
AI_ENABLED=true
AI_PROVIDER=deepseek
DEEPSEEK_API_KEY=isi_di_server
DEEPSEEK_MODEL=deepseek-flash
```

Untuk Gemini, pilih AI_PROVIDER=gemini, isi GEMINI_API_KEY dan GEMINI_MODEL.
Default model Gemini adalah gemini-3.1-flash-lite dengan thinkingLevel=LOW.
Gemini 2.5 Flash-Lite memiliki tarif lebih murah, tetapi aksesnya dibatasi Google
untuk akun yang sudah pernah memakai model 2.5. Jika akun memenuhi syarat, isi
GEMINI_MODEL=gemini-2.5-flash-lite dan GEMINI_THINKING_BUDGET=512.
DeepSeek memakai deepseek-flash dengan reasoning_effort=low.

Untuk endpoint OpenAI-compatible, pilih AI_PROVIDER=openai_compatible,
isi AI_OPENAI_BASE_URL, AI_OPENAI_API_KEY dan AI_OPENAI_MODEL.
Base URL harus HTTPS, misalnya https://api.openai.com/v1.
Default model untuk endpoint OpenAI adalah gpt-5-nano dengan reasoning_effort=low
dan max_completion_tokens. GPT-5 nano tercatat deprecated pada katalog OpenAI,
sehingga ketersediaan model pada akun perlu diperiksa sebelum penggunaan nyata.
Endpoint harus mendukung Chat Completions dan JSON mode response_format.
Untuk model compatible yang memakai max_tokens, isi AI_OPENAI_TOKEN_PARAMETER=max_tokens.
Untuk model yang tidak menyediakan reasoning, isi AI_OPENAI_REASONING_EFFORT=
agar parameter reasoning dihilangkan. Pilihan effort yang diterima adalah low atau medium.
Batas output 2048 token juga mencakup reasoning pada model yang menghitungnya.
Model tertentu memiliki parameter berbeda. Uji model yang dipilih sebelum diaktifkan.

Setelah mengganti konfigurasi, jalankan php artisan config:clear di development
atau bangun ulang config cache sesuai prosedur deployment.
Default AI_ENABLED=false sampai provider siap.

## Database dan retensi

Migration tambahan membuat ai_conversations, ai_chat_turns, dan ai_daily_usage.
Foreign key menghapus percakapan beserta turn ketika akun dihapus.
Isi pesan dan balasan terenkripsi memakai APP_KEY Laravel. Cadangkan APP_KEY
secara aman karena pergantian key memengaruhi pembacaan pesan lama.
Provider tetap menerima teks yang dibutuhkan untuk menjawab konsultasi.
Backend mengambil katalog layanan dan riwayat percakapan itu saja sebagai konteks.

Migration untuk lingkungan yang sudah memiliki tabel aplikasi

```sh
php artisan migrate --path=database/migrations/2026_11_30_000001_create_ai_chat_tables.php
```

Perintah php artisan ai:prune menghapus percakapan yang tidak diperbarui selama
30 hari beserta turn dan counter penggunaan lama. Jadwal harian terdaftar di
routes/console.php. Server deployment perlu menjalankan Laravel scheduler.
Nilai retensi dan kuota ada di config/ai.php.

## Kontrak API

Semua endpoint memakai prefix /api/ai/conversations dan header
Authorization Bearer token serta Accept application/json.

| Metode | Suffix | Hasil |
| --- | --- | --- |
| POST | / | Membuat percakapan, data.id berupa UUID |
| GET | / | Daftar percakapan milik pengguna, 20 per halaman |
| GET | /{id} | Riwayat turn berurutan, 20 per halaman |
| POST | /{id}/messages | Mengirim pesan dan menunggu balasan |
| DELETE | /{id} | Menghapus percakapan yang sedang idle |

Payload pesan

```json
{
  "request_id": "44c01ce0-7550-44c7-a941-043ee0497649",
  "message": "AC saya kurang dingin"
}
```

Buat UUID baru untuk setiap pesan baru. Saat retry karena jaringan terputus,
kirim request_id dan isi pesan yang sama. Turn yang sudah selesai dikembalikan
dari database. Request gagal dapat dicoba sampai total tiga kali.
Riwayat memuat status processing, completed atau failed.
Balasan sukses memuat data.request_id, status, message, reply, services,
error_code dan created_at. Render reply sebagai teks biasa.

Status 409 berarti sedang diproses atau request_id dipakai untuk pesan lain.
Status 422 berarti input/batas percakapan. Status 429 berarti rate limit atau
kuota harian. Status 503 berarti konfigurasi/provider belum tersedia atau respons
provider gagal divalidasi. HTTP 404 juga digunakan untuk percakapan pengguna lain.

## Batas dan harness

- Maksimal 2.000 karakter pesan, 4.000 karakter balasan, dan 3 rekomendasi.
- Katalog dibatasi 40 layanan aktif pertama, deskripsi 250 karakter per layanan.
  Riwayat yang dikirim ke model dibatasi enam turn sukses terakhir.
- Rate limit 10 request API per menit per pengguna, 100 panggilan AI per hari,
  20 percakapan per akun, dan 60 turn per percakapan.
- Penghapusan percakapan mempertahankan counter kuota harian.
- Reservasi database mengunci pengguna dan percakapan sebelum memanggil provider.
  Lease 60 detik menolak pengiriman bersamaan. Timeout provider 25 detik.
  Lease kedaluwarsa dapat diambil alih. Hasil attempt lama tidak menimpa attempt baru.
- Provider, model, URL dan system prompt ditetapkan server.
  Prompt berada di app/Services/Ai/ChatPrompt.php dengan versi jasaku-v1.
- Katalog dan percakapan diperlakukan sebagai data tidak tepercaya.
  ID rekomendasi harus termasuk dalam katalog yang dikirim dan dicek di backend.
- Respons kosong, terpotong, format salah dan ID layanan palsu ditolak.
  Redirect HTTP dimatikan dan respons provider dibatasi 256 KiB.
- Backend memberi saran. Model tidak memiliki alat untuk booking, pembayaran,
  membaca data akun, mengakses URL pengguna atau menjalankan kode.
- Log kegagalan mencatat nama provider dan kelas error. Body provider, isi chat,
  token dan API key dikecualikan dari log aplikasi.

System prompt adalah lapisan instruksi model. Kebenaran seluruh teks balasan dan
ketahanan terhadap setiap variasi prompt injection tetap memerlukan evaluasi model
nyata. Otorisasi, kuota, validasi rekomendasi dan kewenangan tindakan ditegakkan PHP.

## Verifikasi

```sh
php vendor/bin/phpunit tests/Feature/AiChatTest.php
```

Suite memakai SQLite in-memory dan Http::fake. Cakupannya autentikasi,
isolasi pengguna, tiga adaptor provider, enkripsi, retry/idempotensi,
kuota, input berlebih, respons salah, dan kegagalan koneksi.
Panggilan nyata membutuhkan API key dan model yang tersedia di akun provider.

Referensi kontrak provider

- https://api-docs.deepseek.com/api/create-chat-completion/
- https://ai.google.dev/api/generate-content
- https://platform.openai.com/docs/api-reference/chat/create
