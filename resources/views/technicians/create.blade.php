@extends('layouts.app')

@section('title', 'Tambah Teknisi')
@section('page-title', 'Tambah Teknisi')

@section('content')
<div class="container-fluid">
    <div class="page-title mb-4">
        <div class="page-title-icon"><i class="bi bi-person-plus"></i></div>
        <div>
            <h1 class="h3 mb-1">Tambah Teknisi Baru</h1>
            <p class="text-muted small mb-0">Akun login teknisi akan otomatis dibuat dari email &amp; password di bawah.</p>
        </div>
    </div>

    <div class="card border-0 shadow-sm" style="max-width: 760px;">
        <div class="card-body p-4">
            <form action="{{ route('technicians.store') }}" method="POST">
                @csrf

                <div class="row g-3">
                    <div class="col-md-6">
                        <label for="name" class="form-label">Nama Lengkap <span class="text-danger">*</span></label>
                        <input type="text" id="name" name="name" class="form-control @error('name') is-invalid @enderror" value="{{ old('name') }}" required>
                        @error('name')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="phone" class="form-label">Nomor Telepon <span class="text-danger">*</span></label>
                        <input type="text" id="phone" name="phone" class="form-control @error('phone') is-invalid @enderror" value="{{ old('phone') }}" placeholder="0812xxxxxxxx" required>
                        @error('phone')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="email" class="form-label">Email (Untuk Login) <span class="text-danger">*</span></label>
                        <input type="email" id="email" name="email" class="form-control @error('email') is-invalid @enderror" value="{{ old('email') }}" required>
                        @error('email')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="password" class="form-label">Password Login <span class="text-danger">*</span></label>
                        <input type="password" id="password" name="password" class="form-control @error('password') is-invalid @enderror" minlength="6" placeholder="Minimal 6 karakter" required>
                        @error('password')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="specialization" class="form-label">Kategori Spesialisasi <span class="text-danger">*</span></label>
                        <select id="specialization" name="specialization" class="form-select @error('specialization') is-invalid @enderror" required>
                            <option value="">-- Pilih Spesialisasi --</option>
                            <option value="AC" @selected(old('specialization') === 'AC')>Spesialis Jasa AC</option>
                            <option value="Gadget" @selected(old('specialization') === 'Gadget')>Spesialis Jasa Gadget</option>
                            <option value="AC & Gadget" @selected(old('specialization') === 'AC & Gadget')>Spesialis Jasa AC &amp; Gadget</option>
                        </select>
                        @error('specialization')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="status" class="form-label">Status Ketersediaan <span class="text-danger">*</span></label>
                        <select id="status" name="status" class="form-select @error('status') is-invalid @enderror" required>
                            <option value="available" @selected(old('status', 'available') === 'available')>Tersedia (Available)</option>
                            <option value="busy" @selected(old('status') === 'busy')>Sedang Bertugas (Busy)</option>
                            <option value="inactive" @selected(old('status') === 'inactive')>Tidak Aktif (Inactive)</option>
                        </select>
                        @error('status')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-12">
                        <label for="address" class="form-label">Alamat</label>
                        <textarea id="address" name="address" class="form-control @error('address') is-invalid @enderror" rows="3" placeholder="Alamat tempat tinggal / domisili teknisi...">{{ old('address') }}</textarea>
                        @error('address')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>
                </div>

                <div class="mt-4 d-flex gap-2">
                    <button type="submit" class="btn btn-primary">
                        <i class="bi bi-check-circle me-1"></i>Simpan Teknisi
                    </button>
                    <a href="{{ route('technicians.index') }}" class="btn btn-outline-secondary">Kembali</a>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection
