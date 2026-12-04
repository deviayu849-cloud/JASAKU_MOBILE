@extends('layouts.app')

@section('title', 'Tambah Layanan')
@section('page-title', 'Tambah Layanan')

@section('content')
<div class="container-fluid">
    <div class="page-title mb-4">
        <div class="page-title-icon"><i class="bi bi-plus-circle"></i></div>
        <div>
            <h1 class="h3 mb-1">Tambah Layanan Baru</h1>
            <p class="text-muted small mb-0">Tambahkan layanan baru ke katalog Jasa AC atau Jasa Gadget.</p>
        </div>
    </div>

    <div class="card border-0 shadow-sm" style="max-width: 720px;">
        <div class="card-body p-4">
            <form action="{{ route('services.store') }}" method="POST">
                @csrf

                <div class="row g-3">
                    <div class="col-md-8">
                        <label for="name" class="form-label">Nama Layanan <span class="text-danger">*</span></label>
                        <input type="text" id="name" name="name" class="form-control @error('name') is-invalid @enderror" value="{{ old('name') }}" placeholder="Contoh: Cuci AC Split / Ganti Baterai Smartphone" required>
                        @error('name')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-4">
                        <label for="category" class="form-label">Kategori Jasa <span class="text-danger">*</span></label>
                        <select id="category" name="category" class="form-select @error('category') is-invalid @enderror" required>
                            <option value="AC" @selected(old('category', 'AC') === 'AC')>Jasa AC</option>
                            <option value="Gadget" @selected(old('category') === 'Gadget')>Jasa Gadget</option>
                        </select>
                        @error('category')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="price" class="form-label">Harga (Rp) <span class="text-danger">*</span></label>
                        <div class="input-group">
                            <span class="input-group-text">Rp</span>
                            <input type="number" id="price" name="price" class="form-control @error('price') is-invalid @enderror" value="{{ old('price') }}" min="0" step="1000" required>
                        </div>
                        @error('price')<div class="invalid-feedback d-block">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-md-6">
                        <label for="duration_minutes" class="form-label">Estimasi Durasi (Menit) <span class="text-danger">*</span></label>
                        <input type="number" id="duration_minutes" name="duration_minutes" class="form-control @error('duration_minutes') is-invalid @enderror" value="{{ old('duration_minutes', 60) }}" min="15" step="5" required>
                        @error('duration_minutes')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>

                    <div class="col-12">
                        <label for="description" class="form-label">Deskripsi Layanan</label>
                        <textarea id="description" name="description" class="form-control @error('description') is-invalid @enderror" rows="4" placeholder="Jelaskan ruang lingkup pengerjaan layanan ini...">{{ old('description') }}</textarea>
                        @error('description')<div class="invalid-feedback">{{ $message }}</div>@enderror
                    </div>
                </div>

                <div class="mt-4 d-flex gap-2">
                    <button type="submit" class="btn btn-primary">
                        <i class="bi bi-check-circle me-1"></i>Simpan Layanan
                    </button>
                    <a href="{{ route('services.index') }}" class="btn btn-outline-secondary">Kembali</a>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection
