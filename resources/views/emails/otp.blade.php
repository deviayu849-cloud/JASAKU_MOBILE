<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Kode OTP Verifikasi - JASAKU</title>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background-color: #f4f6f9;
            margin: 0;
            padding: 0;
        }
        .container {
            max-width: 520px;
            margin: 30px auto;
            background-color: #ffffff;
            border-radius: 16px;
            overflow: hidden;
            box-shadow: 0 4px 16px rgba(0,0,0,0.06);
            border: 1px solid #e9ecef;
        }
        .header {
            background: linear-gradient(135deg, #1e3a8a, #2563eb);
            padding: 28px 24px;
            text-align: center;
            color: #ffffff;
        }
        .header h1 {
            margin: 0;
            font-size: 24px;
            letter-spacing: 1px;
            font-weight: 700;
        }
        .header p {
            margin: 6px 0 0;
            font-size: 13px;
            opacity: 0.9;
        }
        .content {
            padding: 32px 28px;
            text-align: center;
        }
        .content h2 {
            font-size: 18px;
            color: #1f2937;
            margin-top: 0;
        }
        .content p {
            font-size: 14px;
            color: #4b5563;
            line-height: 1.6;
            margin-bottom: 24px;
        }
        .otp-box {
            display: inline-block;
            background-color: #eff6ff;
            border: 2px dashed #3b82f6;
            border-radius: 12px;
            padding: 16px 36px;
            margin: 10px 0 24px;
        }
        .otp-code {
            font-size: 36px;
            font-weight: 800;
            letter-spacing: 8px;
            color: #1d4ed8;
            font-family: 'Courier New', Courier, monospace;
        }
        .badge-warning {
            display: inline-block;
            background-color: #fef3c7;
            color: #92400e;
            font-size: 12px;
            font-weight: 600;
            padding: 6px 14px;
            border-radius: 20px;
            margin-bottom: 20px;
        }
        .footer {
            background-color: #f8fafc;
            padding: 20px;
            text-align: center;
            font-size: 12px;
            color: #94a3b8;
            border-top: 1px solid #f1f5f9;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>JASAKU</h1>
            <p>Layanan Servis & Pemeliharaan Terpercaya</p>
        </div>
        <div class="content">
            <h2>Verifikasi Akun Baru</h2>
            <p>Halo <strong>{{ $userName }}</strong>,<br>Terima kasih telah mendaftar di <strong>JASAKU</strong>. Gunakan kode verifikasi (OTP) berikut untuk menyelesaikan pendaftaran akun Anda:</p>
            
            <div class="otp-box">
                <span class="otp-code">{{ $otp }}</span>
            </div>

            <div class="badge-warning">
                ⏱️ Kode ini berlaku selama 5 menit
            </div>

            <p style="font-size: 13px; color: #6b7280; margin-top: 8px;">
                Jika Anda tidak merasa mendaftar di aplikasi JASAKU, silakan abaikan email ini. Jangan pernah membagikan kode OTP ini kepada siapa pun demi keamanan akun Anda.
            </p>
        </div>
        <div class="footer">
            &copy; {{ date('Y') }} JASAKU App. Hak cipta dilindungi.
        </div>
    </div>
</body>
</html>

