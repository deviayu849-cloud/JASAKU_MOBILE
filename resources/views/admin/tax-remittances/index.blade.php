@extends('layouts.app')

@section('title', 'Setoran PPN Teknisi')
@section('page-title', 'Setoran PPN Teknisi')

@section('content')
<div class="container-fluid">
    <div class="page-title mb-4">
        <div class="page-title-icon"><i class="bi bi-cash-stack"></i></div>
        <div>
            <h1 class="h3 mb-1">Verifikasi Setoran PPN Cash Teknisi</h1>
            <p class="text-muted small mb-0">
                Pantau dan verifikasi transfer PPN 10% dari transaksi tunai teknisi ke {{ $adminChannel }} <strong>{{ $adminAccount }}</strong>.
            </p>
        </div>
    </div>

    <!-- Admin Pocket Overview -->
    @include('admin.partials.admin-pocket-card', ['adminPocket' => $adminPocket])

    <!-- Summary Cards -->
    <div class="row g-3 mb-4">
        <div class="col-md-4">
            <div class="stats-card">
                <div class="small text-muted text-uppercase fw-bold mb-1">Menunggu Verifikasi</div>
                <div class="fs-4 fw-bold text-info">Rp {{ number_format($stats['pending_total'], 0, ',', '.') }}</div>
                <small class="text-muted">{{ $stats['pending_count'] }} bukti transfer perlu dicek</small>
            </div>
        </div>
        <div class="col-md-4">
            <div class="stats-card">
                <div class="small text-muted text-uppercase fw-bold mb-1">Belum Disetor Teknisi</div>
                <div class="fs-4 fw-bold text-warning">Rp {{ number_format($stats['unpaid_total'], 0, ',', '.') }}</div>
                <small class="text-muted">{{ $stats['unpaid_count'] }} transaksi belum ditransfer</small>
            </div>
        </div>
        <div class="col-md-4">
            <div class="stats-card">
                <div class="small text-muted text-uppercase fw-bold mb-1">PPN Terverifikasi</div>
                <div class="fs-4 fw-bold text-success">Rp {{ number_format($stats['verified_total'], 0, ',', '.') }}</div>
                <small class="text-muted">{{ $stats['verified_count'] }} setoran sudah diterima</small>
            </div>
        </div>
    </div>

    <!-- Filter -->
    <div class="d-flex flex-wrap gap-2 mb-3">
        @php $curStatus = request('status', ''); @endphp
        <a href="{{ route('admin.tax-remittances.index') }}" class="btn btn-sm {{ $curStatus === '' ? 'btn-primary' : 'btn-outline-secondary' }}">Semua</a>
        <a href="{{ route('admin.tax-remittances.index', ['status' => 'pending_verification']) }}" class="btn btn-sm {{ $curStatus === 'pending_verification' ? 'btn-info text-dark' : 'btn-outline-secondary' }}">Menunggu Verifikasi</a>
        <a href="{{ route('admin.tax-remittances.index', ['status' => 'unpaid']) }}" class="btn btn-sm {{ $curStatus === 'unpaid' ? 'btn-warning text-dark' : 'btn-outline-secondary' }}">Belum Disetor</a>
        <a href="{{ route('admin.tax-remittances.index', ['status' => 'verified']) }}" class="btn btn-sm {{ $curStatus === 'verified' ? 'btn-success' : 'btn-outline-secondary' }}">Terverifikasi</a>
        <a href="{{ route('admin.tax-remittances.index', ['status' => 'rejected']) }}" class="btn btn-sm {{ $curStatus === 'rejected' ? 'btn-danger' : 'btn-outline-secondary' }}">Ditolak</a>
    </div>

    <!-- Table -->
    <div class="card border-0 shadow-sm">
        <div class="card-body p-0">
            @if($remittances->isEmpty())
                <div class="text-center py-5 text-muted">
                    <i class="bi bi-inbox fs-1 d-block mb-2"></i>
                    <p class="mb-0">Belum ada data setoran PPN teknisi.</p>
                </div>
            @else
                <div class="table-responsive">
                    <table class="table table-hover align-middle mb-0">
                        <thead>
                            <tr>
                                <th>Teknisi</th>
                                <th>Invoice / Layanan</th>
                                <th>Tunai / PPN 10%</th>
                                <th>Bukti Transfer</th>
                                <th>Status</th>
                                <th class="text-end">Aksi</th>
                            </tr>
                        </thead>
                        <tbody>
                            @foreach($remittances as $item)
                                <tr>
                                    <td>
                                        <div class="fw-semibold">{{ $item->technician?->name ?? 'Teknisi' }}</div>
                                        <small class="text-muted">{{ $item->technician?->phone ?? '-' }}</small>
                                    </td>
                                    <td>
                                        <div class="fw-semibold">{{ $item->invoice?->invoice_number ?? '#' . $item->invoice_id }}</div>
                                        <small class="text-muted">{{ $item->booking?->service?->name ?? '-' }} ({{ $item->booking?->customer?->name ?? '-' }})</small>
                                    </td>
                                    <td>
                                        <div class="small text-muted">Cash: Rp {{ number_format((float) $item->cash_received, 0, ',', '.') }}</div>
                                        <strong class="text-warning">PPN: Rp {{ number_format((float) $item->tax_amount, 0, ',', '.') }}</strong>
                                        @if($item->transfer_reference)
                                            <small class="d-block text-muted">Ref: {{ $item->transfer_reference }}</small>
                                        @endif
                                    </td>
                                    <td>
                                        @if($item->transfer_proof)
                                            <a href="{{ asset('storage/' . $item->transfer_proof) }}" target="_blank" class="btn btn-sm btn-outline-primary">
                                                <i class="bi bi-image me-1"></i>Lihat Bukti
                                            </a>
                                            <small class="d-block text-muted mt-1">{{ $item->submitted_at?->format('d/m/Y H:i') }}</small>
                                        @else
                                            <span class="text-muted small">Belum diunggah</span>
                                        @endif
                                    </td>
                                    <td>
                                        @if($item->status === 'verified')
                                            <span class="badge bg-success">Terverifikasi</span>
                                            <small class="d-block text-muted mt-1">{{ $item->verified_at?->format('d/m/Y H:i') }}</small>
                                        @elseif($item->status === 'pending_verification')
                                            <span class="badge bg-info text-dark">Menunggu Verifikasi</span>
                                        @elseif($item->status === 'rejected')
                                            <span class="badge bg-danger">Ditolak</span>
                                            @if($item->rejection_reason)
                                                <small class="d-block text-danger mt-1">{{ $item->rejection_reason }}</small>
                                            @endif
                                        @else
                                            <span class="badge bg-warning text-dark">Belum Disetor</span>
                                        @endif
                                    </td>
                                    <td class="text-end">
                                        @if($item->status === 'pending_verification')
                                            <div class="d-inline-flex gap-1">
                                                <form action="{{ route('admin.tax-remittances.verify', $item) }}" method="POST" onsubmit="return confirm('Setujui setoran PPN ini?')">
                                                    @csrf
                                                    <button type="submit" class="btn btn-sm btn-success">
                                                        <i class="bi bi-check-lg me-1"></i>Setujui
                                                    </button>
                                                </form>
                                                <button type="button" class="btn btn-sm btn-outline-danger" data-bs-toggle="modal" data-bs-target="#rejectPpnModal{{ $item->id }}">
                                                    <i class="bi bi-x-lg"></i>
                                                </button>
                                            </div>

                                            <div class="modal fade text-start" id="rejectPpnModal{{ $item->id }}" tabindex="-1" aria-hidden="true">
                                                <div class="modal-dialog modal-dialog-centered">
                                                    <div class="modal-content" style="background: var(--bg-surface); border: 1px solid var(--border);">
                                                        <div class="modal-header" style="border-bottom: 1px solid var(--border);">
                                                            <h5 class="modal-title fw-bold">Tolak Setoran PPN</h5>
                                                            <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
                                                        </div>
                                                        <form action="{{ route('admin.tax-remittances.reject', $item) }}" method="POST">
                                                            @csrf
                                                            <div class="modal-body">
                                                                <label class="form-label fw-semibold">Alasan Penolakan <span class="text-danger">*</span></label>
                                                                <textarea name="rejection_reason" class="form-control" rows="3" required placeholder="Contoh: Nominal transfer tidak sesuai atau bukti kurang jelas..."></textarea>
                                                            </div>
                                                            <div class="modal-footer" style="border-top: 1px solid var(--border);">
                                                                <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Batal</button>
                                                                <button type="submit" class="btn btn-danger">Tolak Setoran</button>
                                                            </div>
                                                        </form>
                                                    </div>
                                                </div>
                                            </div>
                                        @else
                                            <span class="text-muted small">-</span>
                                        @endif
                                    </td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                </div>

                <div class="p-3 d-flex justify-content-center">
                    {{ $remittances->links() }}
                </div>
            @endif
        </div>
    </div>
</div>
@endsection
