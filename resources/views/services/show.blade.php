@extends('layouts.app')

@section('title', 'Detail Layanan')
@section('page-title', 'Detail Layanan')

@section('content')
<div class="container-fluid">
    <div class="page-header mb-4">
        <div class="d-flex flex-wrap justify-content-between align-items-center gap-3">
            <div>
                <h1 class="h3 mb-1"><i class="bi bi-wrench-adjustable me-2"></i>{{ $service->name }}</h1>
                <small class="text-muted">Detail layanan dan riwayat pemesanan</small>
            </div>
            <div class="d-flex gap-2">
                <a href="{{ route('services.edit', $service) }}" class="btn btn-warning btn-sm">
                    <i class="bi bi-pencil me-1"></i>Edit
                </a>
                <form action="{{ route('services.destroy', $service) }}" method="POST" onsubmit="return confirm('Yakin ingin menghapus layanan ini?')">
                    @csrf
                    @method('DELETE')
                    <button type="submit" class="btn btn-outline-danger btn-sm">
                        <i class="bi bi-trash me-1"></i>Hapus
                    </button>
                </form>
                <a href="{{ route('services.index') }}" class="btn btn-outline-secondary btn-sm">
                    <i class="bi bi-arrow-left me-1"></i>Kembali
                </a>
            </div>
        </div>
    </div>

    <div class="row g-4">
        <div class="col-lg-5">
            <div class="card border-0 shadow-sm">
                <div class="card-header bg-transparent">
                    <h2 class="h6 mb-0 fw-bold">Informasi Layanan</h2>
                </div>
                <div class="card-body">
                    <dl class="row mb-0">
                        <dt class="col-sm-4 text-muted">Nama</dt>
                        <dd class="col-sm-8 fw-semibold">{{ $service->name }}</dd>

                        <dt class="col-sm-4 text-muted">Kategori</dt>
                        <dd class="col-sm-8"><span class="badge bg-primary">Jasa {{ $service->category ?? 'AC' }}</span></dd>

                        <dt class="col-sm-4 text-muted">Harga</dt>
                        <dd class="col-sm-8 fw-semibold text-success">Rp {{ number_format((float) $service->price, 0, ',', '.') }}</dd>

                        <dt class="col-sm-4 text-muted">Durasi</dt>
                        <dd class="col-sm-8">{{ $service->duration_minutes }} menit</dd>

                        <dt class="col-sm-4 text-muted">Deskripsi</dt>
                        <dd class="col-sm-8 mb-0">{{ $service->description ?: '-' }}</dd>
                    </dl>
                </div>
            </div>
        </div>

        <div class="col-lg-7">
            <div class="card border-0 shadow-sm">
                <div class="card-header bg-transparent">
                    <h2 class="h6 mb-0 fw-bold">Riwayat Pemesanan Layanan Ini</h2>
                </div>
                <div class="card-body p-0">
                    @if($bookings->isEmpty())
                        <div class="text-center py-4 text-muted small">Belum ada pemesanan untuk layanan ini.</div>
                    @else
                        <div class="table-responsive">
                            <table class="table table-hover align-middle mb-0">
                                <thead>
                                    <tr>
                                        <th>ID</th>
                                        <th>Pelanggan</th>
                                        <th>Teknisi</th>
                                        <th>Jadwal</th>
                                        <th>Status</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    @foreach($bookings as $booking)
                                        <tr>
                                            <td><a href="{{ route('bookings.show', $booking) }}">#{{ $booking->id }}</a></td>
                                            <td>{{ $booking->customer?->name ?? '-' }}</td>
                                            <td>{{ $booking->technician?->name ?? '-' }}</td>
                                            <td>{{ $booking->scheduled_date?->format('d/m/Y H:i') ?? '-' }}</td>
                                            <td><span class="badge {{ $booking->status }}">{{ ucfirst(str_replace('_', ' ', $booking->status)) }}</span></td>
                                        </tr>
                                    @endforeach
                                </tbody>
                            </table>
                        </div>
                        <div class="p-3 d-flex justify-content-center">{{ $bookings->links() }}</div>
                    @endif
                </div>
            </div>
        </div>
    </div>
</div>
@endsection
