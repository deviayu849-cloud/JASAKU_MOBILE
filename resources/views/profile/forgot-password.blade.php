@extends('layouts.app')

@section('title', 'Lupa Password')

@section('content')
<div class="container-fluid">
    <div class="page-header mb-4">
        <div class="d-flex align-items-center gap-3">
            <div class="page-title-icon"><i class="bi bi-shield-lock"></i></div>
            <div>
                <h1 class="h3 mb-0">Lupa Password</h1>
                <small class="text-muted">Atur ulang password akun Anda melalui 2 tahap verifikasi</small>
            </div>
        </div>
    </div>

    <!-- Stepper Indicator -->
    <div class="card shadow-sm border-0 mb-4">
        <div class="card-body py-3 px-4">
            <div class="fp-stepper">
                <div class="fp-step {{ $step === 1 ? 'active' : 'completed' }}">
                    <div class="fp-step-circle">
                        @if($step > 1)
                            <i class="bi bi-check-lg"></i>
                        @else
                            1
                        @endif
                    </div>
                    <div class="fp-step-text">
                        <strong>Tahap 1</strong>
                        <small>Verifikasi CAPTCHA</small>
                    </div>
                </div>

                <div class="fp-step-line {{ $step > 1 ? 'completed' : '' }}"></div>

                <div class="fp-step {{ $step === 2 ? 'active' : '' }}">
                    <div class="fp-step-circle">2</div>
                    <div class="fp-step-text">
                        <strong>Tahap 2</strong>
                        <small>Password Baru &amp; Konfirmasi</small>
                    </div>
                </div>
            </div>
        </div>
    </div>

    @if(session('captcha_verified'))
        <div class="alert alert-success d-flex align-items-center gap-2">
            <i class="bi bi-check-circle-fill"></i>
            <span>{{ session('captcha_verified') }}</span>
        </div>
    @endif

    @if($errors->any())
        <div class="alert alert-danger">
            <ul class="mb-0">
                @foreach($errors->all() as $error)
                    <li>{{ $error }}</li>
                @endforeach
            </ul>
        </div>
    @endif

    <div class="card shadow-sm border-0">
        <div class="card-body p-4">
            @if($step === 1)
                <!-- TAHAP 1: VERIFIKASI CAPTCHA -->
                <div class="mb-4">
                    <h5 class="mb-1"><i class="bi bi-1-circle me-2 text-primary"></i>Tahap 1: Verifikasi CAPTCHA</h5>
                    <p class="text-muted small mb-0">
                        Masukkan kode keamanan (CAPTCHA) di bawah ini terlebih dahulu sebelum membuat password baru untuk akun <strong>{{ auth()->user()->email }}</strong>.
                    </p>
                </div>

                <form action="{{ route('profile.forgotPassword.verifyCaptcha') }}" method="POST">
                    @csrf

                    <div style="max-width: 420px;">
                        @include('auth.partials.captcha', [
                            'theme' => 'dark',
                            'labelClass' => 'form-label',
                            'inputClass' => 'form-control',
                            'errorClass' => 'invalid-feedback d-block',
                            'groupClass' => 'mb-3',
                        ])
                    </div>

                    <div class="mt-4 d-flex flex-wrap gap-2">
                        <button type="submit" class="btn btn-primary">
                            Lanjut ke Tahap 2 <i class="bi bi-arrow-right ms-1"></i>
                        </button>
                        <a href="{{ route('profile.editPassword') }}" class="btn btn-outline-secondary">
                            <i class="bi bi-arrow-left me-1"></i>Kembali
                        </a>
                    </div>
                </form>
            @else
                <!-- TAHAP 2: INPUT PASSWORD BARU & KONFIRMASI -->
                <div class="mb-4">
                    <div class="d-inline-flex align-items-center gap-2 px-3 py-1 rounded-pill mb-2" style="background: rgba(16, 185, 129, 0.14); color: #10b981; font-size: 12px; font-weight: 600;">
                        <i class="bi bi-shield-check"></i> CAPTCHA Terverifikasi
                    </div>
                    <h5 class="mb-1"><i class="bi bi-2-circle me-2 text-primary"></i>Tahap 2: Buat Password Baru</h5>
                    <p class="text-muted small mb-0">
                        Masukkan password baru minimal 8 karakter beserta konfirmasinya untuk akun <strong>{{ auth()->user()->email }}</strong>.
                    </p>
                </div>

                <form action="{{ route('profile.forgotPassword.reset') }}" method="POST">
                    @csrf
                    @method('PUT')

                    <div class="row g-3" style="max-width: 560px;">
                        <div class="col-12">
                            <label for="new_password" class="form-label">Password Baru</label>
                            <input
                                type="password"
                                id="new_password"
                                name="password"
                                class="form-control @error('password') is-invalid @enderror"
                                placeholder="Minimal 8 karakter"
                                minlength="8"
                                required
                                autofocus
                            >
                            @error('password')
                                <div class="invalid-feedback">{{ $message }}</div>
                            @enderror
                        </div>

                        <div class="col-12">
                            <label for="new_password_confirmation" class="form-label">Konfirmasi Password Baru</label>
                            <input
                                type="password"
                                id="new_password_confirmation"
                                name="password_confirmation"
                                class="form-control"
                                placeholder="Ulangi password baru"
                                minlength="8"
                                required
                            >
                        </div>
                    </div>

                    <div class="mt-4 d-flex flex-wrap gap-2">
                        <button type="submit" class="btn btn-primary">
                            <i class="bi bi-check-circle me-1"></i>Simpan Password Baru
                        </button>
                        <a href="{{ route('profile.forgotPassword', ['restart' => 1]) }}" class="btn btn-outline-secondary">
                            <i class="bi bi-arrow-counterclockwise me-1"></i>Ulangi Tahap 1
                        </a>
                        <a href="{{ route('profile.editPassword') }}" class="btn btn-outline-secondary">
                            Batal
                        </a>
                    </div>
                </form>
            @endif
        </div>
    </div>
</div>

<style>
    .fp-stepper {
        display: flex;
        align-items: center;
        gap: 16px;
        max-width: 540px;
    }
    .fp-step {
        display: flex;
        align-items: center;
        gap: 10px;
        opacity: 0.55;
    }
    .fp-step.active,
    .fp-step.completed {
        opacity: 1;
    }
    .fp-step-circle {
        width: 34px;
        height: 34px;
        border-radius: 50%;
        display: flex;
        align-items: center;
        justify-content: center;
        font-weight: 700;
        font-size: 14px;
        border: 2px solid var(--border, rgba(255, 255, 255, 0.16));
        color: var(--text-secondary, #94a3b8);
        flex-shrink: 0;
    }
    .fp-step.active .fp-step-circle {
        background: var(--blue-600, #2563eb);
        border-color: var(--blue-500, #3b82f6);
        color: #ffffff;
        box-shadow: 0 0 0 4px rgba(37, 99, 235, 0.2);
    }
    .fp-step.completed .fp-step-circle {
        background: #10b981;
        border-color: #10b981;
        color: #ffffff;
    }
    .fp-step-text strong {
        display: block;
        font-size: 13px;
        line-height: 1.2;
    }
    .fp-step-text small {
        display: block;
        font-size: 11.5px;
        color: var(--text-secondary, #94a3b8);
    }
    .fp-step-line {
        flex: 1;
        height: 2px;
        background: var(--border, rgba(255, 255, 255, 0.12));
        min-width: 28px;
    }
    .fp-step-line.completed {
        background: #10b981;
    }
    @media (max-width: 576px) {
        .fp-stepper {
            flex-direction: column;
            align-items: flex-start;
            gap: 10px;
        }
        .fp-step-line {
            display: none;
        }
    }
</style>
@endsection
