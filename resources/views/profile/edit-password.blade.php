@extends('layouts.app')

@section('title', 'Ubah Password')

@section('content')
<div class="container-fluid">
    <div class="page-header mb-4">
        <div class="d-flex align-items-center gap-3">
            <div class="page-title-icon"><i class="bi bi-key"></i></div>
            <div>
                <h1 class="h3 mb-0">Ubah Password</h1>
                <small class="text-muted">Perbarui password akun Anda untuk keamanan</small>
            </div>
        </div>
    </div>

    @if(session('success'))
        <div class="alert alert-success">{{ session('success') }}</div>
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
            <form action="{{ route('profile.updatePassword') }}" method="POST">
                @csrf
                @method('PUT')

                <div class="row g-3">
                    <div class="col-md-12">
                        <div class="d-flex justify-content-between align-items-center mb-1">
                            <label class="form-label mb-0">Password Saat Ini</label>
                            <a href="{{ route('profile.forgotPassword') }}" class="small text-decoration-none" style="color: var(--blue-400, #60a5fa); font-weight: 600;">
                                <i class="bi bi-question-circle me-1"></i>Lupa Password?
                            </a>
                        </div>
                        <input type="password" name="current_password" class="form-control" required>
                    </div>

                    <div class="col-md-12">
                        <label class="form-label">Password Baru</label>
                        <input type="password" name="password" class="form-control" required>
                    </div>

                    <div class="col-md-12">
                        <label class="form-label">Konfirmasi Password Baru</label>
                        <input type="password" name="password_confirmation" class="form-control" required>
                    </div>
                </div>

                @php
                    $dashboardRoute = match(auth()->user()->role) {
                        'admin' => route('dashboard'),
                        'technician' => route('technician.dashboard'),
                        default => route('customer.dashboard'),
                    };
                @endphp

                <div class="mt-4 d-flex flex-wrap align-items-center gap-2">
                    <button type="submit" class="btn btn-primary">Simpan Password</button>
                    <a href="{{ route('profile.forgotPassword') }}" class="btn btn-outline-warning">
                        <i class="bi bi-shield-lock me-1"></i>Lupa Password
                    </a>
                    <a href="{{ $dashboardRoute }}" class="btn btn-outline-secondary">Kembali</a>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection
