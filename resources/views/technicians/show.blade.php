@extends('layouts.app')

@section('title', 'Detail Teknisi')
@section('page-title', 'Detail Teknisi')

@section('content')
<div class="container-fluid">
    <div class="page-header mb-4">
        <div class="d-flex flex-wrap justify-content-between align-items-center gap-3">
            <div>
                <h1 class="h3 mb-1"><i class="bi bi-person-badge me-2"></i>{{ $technician->name }}</h1>
                <small class="text-muted">Detail profil teknisi dan riwayat penugasan</small>
            </div>
            <div class="d-flex gap-2">
                <a href="{{ route('technicians.edit', $technician) }}" class="btn btn-warning btn-sm">
                    <i class="bi bi-pencil me-1"></i>Edit
                </a>
                <a href="{{ route('technicians.index') }}" class="btn btn-outline-secondary btn-sm">
                    <i class="bi bi-arrow-left me-1"></i>Kembali
                </a>
            </div>
        </div>
    </div>

    <div class="row g-4">
        <div class="col-lg-5">
            <div class="card border-0 shadow-sm">
                <div class="card-header bg-transparent">
                    <h2 class="h6 mb-0 fw-bold">Informasi Teknisi</h2>
                </div>
                <div class="card-body">
                    <dl class="row mb-0">
                        <dt class="col-sm-4 text-muted">Nama</dt>
                        <dd class="col-sm-8 fw-semibold">{{ $technician->name }}</dd>

                        <dt class="col-sm-4 text-muted">Email</dt>
                        <dd class="col-sm-8">{{ $technician->email }}</dd>

                        <dt class="col-sm-4 text-muted">Telepon</dt>
                        <dd class="col-sm-8">{{ $technician->phone }}</dd>

                        <dt class="col-sm-4 text-muted">Spesialisasi</dt>
                        <dd class="col-sm-8"><span class="badge bg-primary">{{ $technician->specialization }}</span></dd>

                        <dt class="col-sm-4 text-muted">Status</dt>
                        <dd class="col-sm-8">
                            @if($technician->status === 'available')
                                <span class="badge bg-success">Tersedia</span>
                            @elseif($technician->status === 'busy')
                                <span class="badge bg-warning text-dark">Sedang Bertugas</span>
                            @else
                                <span class="badge bg-secondary">Tidak Aktif</span>
                            @endif
                        </dd>

                        <dt class="col-sm-4 text-muted">Alamat</dt>
                        <dd class="col-sm-8 mb-0">{{ $technician->address ?: '-' }}</dd>
                    </dl>
                </div>
            </div>
        </div>

        <div class="col-lg-7">
            <div class="card border-0 shadow-sm">
                <div class="card-header bg-transparent">
                    <h2 class="h6 mb-0 fw-bold">Riwayat Pemesanan Ditangani</h2>
                </div>
                <div class="card-body p-0">
                    @if($bookings->isEmpty())
                        <div class="text-center py-4 text-muted small">Belum ada riwayat pemesanan untuk teknisi ini.</div>
                    @else
                        <div class="table-responsive">
                            <table class="table table-hover align-middle mb-0">
                                <thead>
                                    <tr>
                                        <th>ID</th>
                                        <th>Pelanggan</th>
                                        <th>Layanan</th>
                                        <th>Jadwal</th>
                                        <th>Status</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    @foreach($bookings as $booking)
                                        <tr>
                                            <td><a href="{{ route('bookings.show', $booking) }}">#{{ $booking->id }}</a></td>
                                            <td>{{ $booking->customer?->name ?? '-' }}</td>
                                            <td>{{ $booking->service?->name ?? '-' }}</td>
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
