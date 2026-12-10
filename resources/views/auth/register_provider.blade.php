<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Daftar Teknisi - JASAKU | Layanan AC &amp; Gadget Profesional</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700;800&display=swap" rel="stylesheet">
    <style>
        *{box-sizing:border-box;margin:0;padding:0}
        :root{
            --blue-300:#93c5fd;--blue-400:#60a5fa;--blue-500:#3b82f6;--blue-600:#2563eb;--blue-700:#1d4ed8;
            --success:#10b981;--danger:#ef4444;--warning:#f59e0b;--info:#06b6d4;
            --bg-dark:#0b1120;--bg-panel:#111827;--bg-elevated:#1a2234;
            --border:rgba(255,255,255,0.08);--text-primary:#f1f5f9;
            --text-secondary:#94a3b8;--text-muted:#64748b;
            --radius-sm:6px;--radius-md:10px;--radius-lg:14px;--radius-xl:20px;
            --shadow-lg:0 20px 60px rgba(0,0,0,0.5);--tr:all 0.2s cubic-bezier(0.4,0,0.2,1);
        }
        html,body{height:100%;font-family:'Inter',-apple-system,BlinkMacSystemFont,sans-serif;-webkit-font-smoothing:antialiased;}
        body{display:flex;flex-direction:column;min-height:100vh;background:var(--bg-dark);color:var(--text-primary);}
        .top-nav{background:var(--bg-panel);border-bottom:1px solid var(--border);padding:0 32px;height:60px;display:flex;align-items:center;flex-shrink:0;}
        .nav-brand{display:flex;align-items:center;gap:10px;text-decoration:none;}
        .brand-logo-sm{width:32px;height:32px;background:linear-gradient(135deg,var(--blue-600),var(--blue-400));border-radius:var(--radius-md);display:flex;align-items:center;justify-content:center;box-shadow:0 2px 8px rgba(37,99,235,0.35);}
        .brand-logo-sm i{color:#fff;font-size:16px;}
        .brand-name{font-size:16px;font-weight:800;color:var(--text-primary);letter-spacing:-.5px;}
        .brand-name span{color:var(--blue-400);}
        .nav-links{margin-left:auto;display:flex;align-items:center;gap:4px;}
        .nav-link-item{display:flex;align-items:center;gap:6px;padding:7px 14px;border:1px solid transparent;border-radius:var(--radius-md);color:var(--text-secondary);text-decoration:none;font-size:13px;font-weight:500;transition:var(--tr);}
        .nav-link-item:hover{background:var(--bg-elevated);border-color:var(--border);color:var(--text-primary);}
        .auth-wrap{flex:1;display:flex;align-items:center;justify-content:center;padding:40px 24px;}
        .auth-container{width:100%;max-width:1100px;display:grid;grid-template-columns:1fr 480px;gap:80px;align-items:center;}
        .hero-side{color:var(--text-primary);}
        .hero-eyebrow{display:inline-flex;align-items:center;gap:8px;background:rgba(245,158,11,.12);border:1px solid rgba(245,158,11,.28);border-radius:20px;padding:4px 14px;font-size:12px;font-weight:600;color:var(--warning);margin-bottom:24px;letter-spacing:.5px;text-transform:uppercase;}
        .hero-side h1{font-size:48px;font-weight:800;line-height:1.1;letter-spacing:-1.5px;color:var(--text-primary);margin-bottom:18px;}
        .hero-side h1 span{color:var(--blue-400);}
        .hero-side p{font-size:16px;color:var(--text-secondary);line-height:1.7;max-width:440px;margin-bottom:36px;}
        .feature-list{display:flex;flex-direction:column;gap:12px;}
        .feature-item{display:flex;align-items:center;gap:14px;padding:14px 16px;background:var(--bg-panel);border:1px solid var(--border);border-radius:var(--radius-md);transition:var(--tr);}
        .feature-item:hover{border-color:rgba(37,99,235,.3);transform:translateX(4px);}
        .feature-icon{width:36px;height:36px;border-radius:var(--radius-sm);background:rgba(37,99,235,.12);display:flex;align-items:center;justify-content:center;flex-shrink:0;font-size:16px;color:var(--blue-400);}
        .feature-icon.green{background:rgba(16,185,129,.12);color:var(--success);}
        .feature-icon.amber{background:rgba(245,158,11,.12);color:var(--warning);}
        .feature-item span{font-size:13.5px;font-weight:500;color:var(--text-secondary);}
        .login-card{background:var(--bg-panel);border:1px solid var(--border);border-radius:var(--radius-xl);box-shadow:var(--shadow-lg);padding:40px;}
        .card-header-area{text-align:center;margin-bottom:28px;}
        .card-logo{width:48px;height:48px;background:linear-gradient(135deg,var(--blue-600),var(--blue-400));border-radius:14px;display:flex;align-items:center;justify-content:center;margin:0 auto 16px;box-shadow:0 4px 16px rgba(37,99,235,.4);}
        .card-logo i{color:#fff;font-size:22px;}
        .card-header-area h2{font-size:22px;font-weight:700;color:var(--text-primary);letter-spacing:-.5px;margin-bottom:6px;}
        .card-header-area p{font-size:13px;color:var(--text-muted);}
        .form-group{margin-bottom:16px;}
        .f-label{display:block;font-size:11px;font-weight:700;letter-spacing:.8px;text-transform:uppercase;color:var(--text-muted);margin-bottom:6px;}
        .f-control{width:100%;padding:10px 14px;background:var(--bg-elevated);border:1px solid var(--border);border-radius:var(--radius-sm);color:var(--text-primary);font-size:14px;font-family:'Inter',sans-serif;transition:var(--tr);outline:none;}
        .f-control::placeholder{color:var(--text-muted);}
        .f-control:focus{border-color:var(--blue-500);box-shadow:0 0 0 3px rgba(37,99,235,.15);}
        .f-control.is-invalid{border-color:var(--danger);}
        select.f-control option{background:var(--bg-panel);color:var(--text-primary);}
        .pw-wrap{position:relative;}
        .pw-wrap .f-control{padding-right:42px;}
        .pw-toggle{position:absolute;right:10px;top:50%;transform:translateY(-50%);border:none;background:transparent;color:#64748b;cursor:pointer;width:30px;height:30px;display:inline-flex;align-items:center;justify-content:center;border-radius:6px;transition:var(--tr);padding:0;}
        .pw-toggle:hover{color:var(--blue-400);background:rgba(59,130,246,0.12);}
        .f-error{font-size:12px;color:var(--danger);margin-top:5px;font-weight:500;}
        .login-alert{padding:11px 14px;border-radius:var(--radius-sm);background:rgba(239,68,68,.1);border:1px solid rgba(239,68,68,.25);color:#fca5a5;font-size:13px;margin-bottom:18px;}
        .login-alert ul{margin:0;padding-left:18px;}
        .btn-login{width:100%;padding:11px;background:linear-gradient(135deg,var(--blue-600),var(--blue-500));border:none;border-radius:var(--radius-sm);color:white;font-size:14px;font-weight:600;font-family:'Inter',sans-serif;cursor:pointer;transition:var(--tr);display:flex;align-items:center;justify-content:center;gap:8px;box-shadow:0 2px 10px rgba(37,99,235,.35);}
        .btn-login:hover{background:linear-gradient(135deg,var(--blue-700),var(--blue-600));transform:translateY(-1px);box-shadow:0 4px 16px rgba(37,99,235,.45);}
        .btn-login:active{transform:translateY(0);}
        .card-footer-text{text-align:center;font-size:13px;color:var(--text-muted);margin-top:20px;}
        .card-footer-text a{color:var(--blue-400);text-decoration:none;font-weight:600;}
        .card-footer-text a:hover{color:var(--blue-300);}
        .page-footer{border-top:1px solid var(--border);padding:20px 32px;text-align:center;font-size:12px;color:var(--text-muted);}
        .footer-links{display:flex;justify-content:center;gap:20px;margin-bottom:8px;}
        .footer-links a{color:var(--text-muted);text-decoration:none;}
        .footer-links a:hover{color:var(--text-secondary);}
        @keyframes fadeUp{from{opacity:0;transform:translateY(20px);}to{opacity:1;transform:translateY(0);}}
        .hero-side{animation:fadeUp .5s ease forwards;}
        .login-card{animation:fadeUp .5s ease .15s both;}
        @media(max-width:900px){.auth-container{grid-template-columns:1fr;max-width:480px;gap:40px;}.hero-side h1{font-size:36px;}.hero-side{text-align:center;}.hero-side p{margin:0 auto 28px;}}
        @media(max-width:600px){.auth-wrap{padding:20px 16px;}.login-card{padding:28px 24px;}.hero-side{display:none;}.top-nav{padding:0 16px;}}
    </style>
</head>
<body>
    <nav class="top-nav">
        <a class="nav-brand" href="/">
            <div class="brand-logo-sm"><i class="bi bi-snow"></i></div>
            <div class="brand-name">JASA<span>KU</span></div>
        </a>
        <div class="nav-links">
            <a class="nav-link-item" href="{{ route('register') }}"><i class="bi bi-person-plus"></i> Daftar Customer</a>
            <a class="nav-link-item" href="{{ route('login') }}">Masuk</a>
        </div>
    </nav>

    <div class="auth-wrap">
        <div class="auth-container">
            <!-- Hero Side -->
            <div class="hero-side">
                <div class="hero-eyebrow"><i class="bi bi-briefcase"></i> Mitra Teknisi JASAKU</div>
                <h1>Bergabung Jadi<br><span>Mitra Teknisi</span></h1>
                <p>Kembangkan penghasilan Anda bersama JASAKU. Terima pesanan servis AC dan gadget secara fleksibel dengan jadwal teratur dan sistem transparan.</p>
                <div class="feature-list">
                    <div class="feature-item">
                        <div class="feature-icon"><i class="bi bi-calendar-check"></i></div>
                        <span>Pesanan Masuk Terjadwal &amp; Real-Time</span>
                    </div>
                    <div class="feature-item">
                        <div class="feature-icon green"><i class="bi bi-wallet2"></i></div>
                        <span>Penghasilan Transparan &amp; Riwayat Tersimpan Rapi</span>
                    </div>
                    <div class="feature-item">
                        <div class="feature-icon amber"><i class="bi bi-star-half"></i></div>
                        <span>Rating &amp; Ulasan Pelanggan Terpercaya</span>
                    </div>
                </div>
            </div>

            <!-- Register Provider Card -->
            <div class="login-card">
                <div class="card-header-area">
                    <div class="card-logo"><i class="bi bi-briefcase"></i></div>
                    <h2>Daftar Mitra Teknisi</h2>
                    <p>Lengkapi data di bawah untuk mendaftar sebagai penyedia jasa</p>
                </div>

                @if($errors->any())
                    <div class="login-alert">
                        <ul>
                            @foreach($errors->all() as $error)
                                <li>{{ $error }}</li>
                            @endforeach
                        </ul>
                    </div>
                @endif

                <form action="{{ route('auth.register.provider') }}" method="POST" novalidate>
                    @csrf

                    <div class="form-group">
                        <label for="name" class="f-label">Nama Lengkap</label>
                        <input type="text" class="f-control @error('name') is-invalid @enderror"
                               id="name" name="name" value="{{ old('name') }}"
                               placeholder="Ahmad Teknisi" required autofocus>
                        @error('name')<div class="f-error">{{ $message }}</div>@enderror
                    </div>

                    <div class="form-group">
                        <label for="email" class="f-label">Email Address</label>
                        <input type="email" class="f-control @error('email') is-invalid @enderror"
                               id="email" name="email" value="{{ old('email') }}"
                               placeholder="teknisi@contoh.com" required>
                        @error('email')<div class="f-error">{{ $message }}</div>@enderror
                    </div>

                    <div class="form-group">
                        <label for="phone" class="f-label">Nomor Telepon</label>
                        <input type="tel" class="f-control @error('phone') is-invalid @enderror"
                               id="phone" name="phone" value="{{ old('phone') }}"
                               placeholder="0812 3456 7890" required>
                        @error('phone')<div class="f-error">{{ $message }}</div>@enderror
                    </div>

                    <div class="form-group">
                        <label for="specialization" class="f-label">Jenis Jasa *</label>
                        <select id="specialization" name="specialization"
                                class="f-control @error('specialization') is-invalid @enderror" required>
                            <option value="">Pilih jenis jasa</option>
                            <option value="AC" @selected(old('specialization') === 'AC')>Penyedia Jasa AC</option>
                            <option value="Gadget" @selected(old('specialization') === 'Gadget')>Penyedia Jasa Gadget</option>
                        </select>
                        @error('specialization')<div class="f-error">{{ $message }}</div>@enderror
                    </div>

                    <div class="form-group">
                        <label for="address" class="f-label">Alamat</label>
                        <textarea class="f-control @error('address') is-invalid @enderror"
                                  id="address" name="address" rows="2" placeholder="Jl. Raya ..." required>{{ old('address') }}</textarea>
                        @error('address')<div class="f-error">{{ $message }}</div>@enderror
                    </div>

                    <div class="form-group">
                        <label for="password" class="f-label">Kata Sandi</label>
                        <div class="pw-wrap">
                            <input type="password" class="f-control @error('password') is-invalid @enderror"
                                   id="password" name="password" placeholder="••••••••" required>
                            <button type="button" class="pw-toggle" data-toggle-pw="password"
                                    aria-label="Lihat atau sembunyikan kata sandi" title="Lihat kata sandi">
                                <i class="bi bi-eye"></i>
                            </button>
                        </div>
                        @error('password')<div class="f-error">{{ $message }}</div>@enderror
                    </div>

                    <div class="form-group">
                        <label for="password_confirmation" class="f-label">Konfirmasi Kata Sandi</label>
                        <div class="pw-wrap">
                            <input type="password" class="f-control"
                                   id="password_confirmation" name="password_confirmation" placeholder="••••••••" required>
                            <button type="button" class="pw-toggle" data-toggle-pw="password_confirmation"
                                    aria-label="Lihat atau sembunyikan konfirmasi kata sandi" title="Lihat kata sandi">
                                <i class="bi bi-eye"></i>
                            </button>
                        </div>
                    </div>

                    @include('auth.partials.captcha', ['theme' => 'dark'])

                    <button type="submit" class="btn-login" style="margin-top:24px;">
                        <i class="bi bi-person-check"></i> Daftar sebagai Teknisi
                    </button>
                </form>

                <div class="card-footer-text">
                    Sudah punya akun? <a href="{{ route('login') }}">Masuk di sini</a>
                </div>
                <div class="card-footer-text" style="margin-top:10px;">
                    Ingin daftar sebagai pelanggan? <a href="{{ route('register') }}">Daftar Customer</a>
                </div>
            </div>
        </div>
    </div>

    <footer class="page-footer">
        <div class="footer-links">
            <a href="#">Tentang Kami</a>
            <a href="#">Kebijakan Privasi</a>
            <a href="#">Syarat &amp; Ketentuan</a>
            <a href="#">Bantuan</a>
        </div>
        &copy; {{ date('Y') }} JASAKU. Semua hak dilindungi.
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        document.querySelectorAll('[data-toggle-pw]').forEach(function (btn) {
            btn.addEventListener('click', function () {
                const input = document.getElementById(btn.getAttribute('data-toggle-pw'));
                const icon = btn.querySelector('i');
                if (!input || !icon) return;
                const isHidden = input.type === 'password';
                input.type = isHidden ? 'text' : 'password';
                icon.className = isHidden ? 'bi bi-eye-slash' : 'bi bi-eye';
                btn.title = isHidden ? 'Sembunyikan kata sandi' : 'Lihat kata sandi';
            });
        });
    </script>
</body>
</html>
