@extends('layouts.app')

@section('title', 'Manajemen Teknisi')
@section('page-title', 'Manajemen Teknisi')

@section('content')
<div class="container-fluid">
    <div class="page-header mb-4">
        <div class="d-flex flex-wrap justify-content-between align-items-center gap-3">
            <div>
                <h1 class="h3 mb-0"><i class="bi bi-people me-2"></i>Manajemen Teknisi</h1>
                <small class="text-muted">Kelola data teknisi, spesialisasi jasa, dan status ketersediaan</small>
            </div>
            <a href="{{ route('technicians.create') }}" class="btn btn-primary">
                <i class="bi bi-plus-lg me-1"></i>Tambah Teknisi
            </a>
        </div>
    </div>

    @if($technicians->isEmpty())
        <div class="card border-0 shadow-sm text-center py-5">
            <i class="bi bi-people fs-1 text-muted mb-2"></i>
            <h5 class="text-muted">Belum Ada Teknisi</h5>
            <p class="text-muted small mb-3">Tambahkan teknisi spesialis Jasa AC atau Jasa Gadget.</p>
            <div>
                <a href="{{ route('technicians.create') }}" class="btn btn-primary btn-sm">Tambah Teknisi</a>
            </div>
        </div>
    @else
        <div class="card border-0 shadow-sm">
            <div class="table-responsive">
                <table class="table table-hover align-middle mb-0">
                    <thead>
                        <tr>
                            <th>Nama Teknisi</th>
                            <th>Kontak</th>
                            <th>Spesialisasi</th>
                            <th>Status</th>
                            <th class="text-end">Aksi</th>
                        </tr>
                    </thead>
                    <tbody>
                        @foreach($technicians as $technician)
                            <tr>
                                <td>
                                    <div class="fw-semibold">{{ $technician->name }}</div>
                                    <small class="text-muted">{{ Str::limit($technician->address ?: '-', 45) }}</small>
                                </td>
                                <td>
                                    <div>{{ $technician->email }}</div>
                                    <small class="text-muted">{{ $technician->phone }}</small>
                                </td>
                                <td>
                                    <span class="badge bg-primary">{{ $technician->specialization }}</span>
                                </td>
                                <td>
                                    @if($technician->status === 'available')
                                        <span class="badge bg-success">Tersedia</span>
                                    @elseif($technician->status === 'busy')
                                        <span class="badge bg-warning text-dark">Sedang Bertugas</span>
                                    @else
                                        <span class="badge bg-secondary">Tidak Aktif</span>
                                    @endif
                                </td>
                                <td class="text-end">
                                    <div class="btn-group btn-group-sm">
                                        <a href="{{ route('technicians.show', $technician) }}" class="btn btn-outline-primary">Detail</a>
                                        <a href="{{ route('technicians.edit', $technician) }}" class="btn btn-outline-warning">Edit</a>
                                        <form action="{{ route('technicians.destroy', $technician) }}" method="POST" class="d-inline" onsubmit="return confirm('Yakin ingin menghapus teknisi ini?')">
                                            @csrf
                                            @method('DELETE')
                                            <button type="submit" class="btn btn-outline-danger">Hapus</button>
                                        </form>
                                    </div>
                                </td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
        </div>

        <div class="mt-3 d-flex justify-content-center">
            {{ $technicians->links() }}
        </div>
    @endif
</div>
@endsection
