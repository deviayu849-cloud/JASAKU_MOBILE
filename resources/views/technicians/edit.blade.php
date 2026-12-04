@extends('layouts.app')

@section('title', 'Edit Teknisi')
@section('page-title', 'Edit Teknisi')

@section('content')
<div class="container-fluid">
    <div class="page-title mb-4">
        <div class="page-title-icon"><i class="bi bi-pencil-square"></i></div>
        <div>
            <h1 class="h3 mb-1">Edit Teknisi: {{ $technician->name }}</h1>
            <p class="text-muted small mb-0">Perbarui informasi kontak, spesialisasi jasa, dan status teknisi.</p>
        </div>
    </div>

    <div class="card border-0 shadow-sm" style="max-width: 760px;">
        <div class="card-body p-4">
            <form action="{{ route('technicians.update', $technician) }}" method="POST">
                @csrf
                @method('PUT')

                <div class="row g-3">
                    <div class="col-md-6">
                        <label for="name" class="form-label">Nama Lengkap <span class="text-danger">*</span></label>
                        <input type="text" id="name" name="name" class="form-control @error('name') is-invalid @enderror" value="{{ old('name', $technician->name) }}" required>
                        @error('name')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="phone" class="form-label">Nomor Telepon <span class="text-danger">*</span></label>
                        <input type="text" id="phone" name="phone" class="form-control @error('phone') is-invalid @enderror" value="{{ old('phone', $technician->phone) }}" required>
                        @error('phone')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="email" class="form-label">Email <span class="text-danger">*</span></label>
                        <input type="email" id="email" name="email" class="form-control @error('email') is-invalid @enderror" value="{{ old('email', $technician->email) }}" required>
                        @error('email')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="status" class="form-label">Status Ketersediaan <span class="text-danger">*</span></label>
                        <select id="status" name="status" class="form-select @error('status') is-invalid @enderror" required>
                            <option value="available" @selected(old('status', $technician->status) === 'available')>Tersedia (Available)</option>
                            <option value="busy" @selected(old('status', $technician->status) === 'busy')>Sedang Bertugas (Busy)</option>
                            <option value="inactive" @selected(old('status', $technician->status) === 'inactive')>Tidak Aktif (Inactive)</option>
                        </select>
                        @error('status')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-12">
                        <label for="specialization" class="form-label">Spesialisasi Jasa <span class="text-danger">*</span></label>
                        <input type="text" id="specialization" name="specialization" list="specializationOptions" class="form-control @error('specialization') is-invalid @enderror" value="{{ old('specialization', $technician->specialization) }}" required>
                        <datalist id="specializationOptions">
                            <option value="AC">
                            <option value="Gadget">
                            <option value="AC & Gadget">
                            <option value="AC Split & Maintenance">
                            <option value="Gadget Smartphone & Laptop">
                        </datalist>
                        <small class="text-muted">Sertakan kata <strong>AC</strong> atau <strong>Gadget</strong> agar cocok otomatis di form pemesanan.</small>
                        @error('specialization')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-12">
                        <label for="address" class="form-label">Alamat</label>
                        <textarea id="address" name="address" class="form-control @error('address') is-invalid @enderror" rows="3">{{ old('address', $technician->address) }}</textarea>
                        @error('address')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>
                </div>

                <div class="mt-4 d-flex gap-2">
                    <button type="submit" class="btn btn-primary">
                        <i class="bi bi-check-circle me-1"></i>Simpan Perubahan
                    </button>
                    <a href="{{ route('technicians.show', $technician) }}" class="btn btn-outline-secondary">Batal</a>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection
