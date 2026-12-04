@extends('layouts.app')

@section('title', 'Setoran PPN Cash')
@section('page-title', 'Setoran PPN Cash')

@section('content')
<div class="container-fluid">
    <div class="page-title mb-4">
        <div class="page-title-icon"><i class="bi bi-send-check"></i></div>
        <div>
            <h1 class="h3 mb-1">Setoran PPN Transaksi Tunai</h1>
            <p class="text-muted small mb-0">
                Setorkan PPN 10% dari pembayaran tunai pelanggan ke DANA Admin JASAKU.
            </p>
        </div>
    </div>

    <!-- Admin DANA Destination Card -->
    <div class="card border-0 shadow-sm mb-4" style="border-left: 4px solid var(--blue-500) !important;">
        <div class="card-body d-flex flex-wrap align-items-center justify-content-between gap-3">
            <div class="d-flex align-items-center gap-3">
                <div style="width: 48px; height: 48px; border-radius: 12px; background: linear-gradient(135deg, #2563eb, #06b6d4); color: #fff; display: flex; align-items: center; justify-content: center; font-size: 22px; flex-shrink: 0;">
                    <i class="bi bi-wallet2"></i>
                </div>
                <div>
                    <div class="small text-muted">Tujuan Transfer PPN (E-Wallet {{ $adminChannel }})</div>
                    <div class="fs-5 fw-bold" style="letter-spacing: 0.5px;">
                        <span id="adminDanaNumber">{{ $adminAccount }}</span>
                        <span class="badge bg-primary ms-2" style="font-size: 11px;">{{ $adminChannel }}</span>
                    </div>
                    <div class="small text-muted">Atas Nama: <strong>{{ $adminAccountName }}</strong></div>
                </div>
            </div>
            <button type="button" class="btn btn-outline-primary" onclick="copyDanaNumber(this)">
                <i class="bi bi-clipboard me-1"></i>Salin Nomor DANA
            </button>
        </div>
    </div>

    <!-- Summary Stats -->
    <div class="row g-3 mb-4">
        <div class="col-md-4">
            <div class="stats-card">
                <div class="small text-muted text-uppercase fw-bold mb-1">Belum Disetor</div>
                <div class="fs-4 fw-bold text-warning">Rp {{ number_format($stats['unpaid_total'], 0, ',', '.') }}</div>
                <small class="text-muted">{{ $stats['unpaid_count'] }} transaksi menunggu transfer</small>
            </div>
        </div>
        <div class="col-md-4">
            <div class="stats-card">
                <div class="small text-muted text-uppercase fw-bold mb-1">Menunggu Verifikasi</div>
                <div class="fs-4 fw-bold text-info">Rp {{ number_format($stats['pending_total'], 0, ',', '.') }}</div>
                <small class="text-muted">{{ $stats['pending_count'] }} bukti transfer dicek admin</small>
            </div>
        </div>
        <div class="col-md-4">
            <div class="stats-card">
                <div class="small text-muted text-uppercase fw-bold mb-1">Sudah Terverifikasi</div>
                <div class="fs-4 fw-bold text-success">Rp {{ number_format($stats['verified_total'], 0, ',', '.') }}</div>
                <small class="text-muted">{{ $stats['verified_count'] }} setoran selesai</small>
            </div>
        </div>
    </div>

    <!-- Remittances Table -->
    <div class="card border-0 shadow-sm">
        <div class="card-header bg-transparent d-flex align-items-center justify-content-between">
            <h2 class="h6 mb-0 fw-bold"><i class="bi bi-list-ul me-2 text-primary"></i>Daftar Kewajiban Setoran PPN</h2>
        </div>
        <div class="card-body p-0">
            @if($remittances->isEmpty())
                <div class="text-center py-5 text-muted">
                    <i class="bi bi-check-circle fs-1 d-block mb-2 text-success"></i>
                    <p class="mb-0">Belum ada kewajiban setoran PPN dari transaksi tunai.</p>
                </div>
            @else
                <div class="table-responsive">
                    <table class="table table-hover align-middle mb-0">
                        <thead>
                            <tr>
                                <th>Invoice / Layanan</th>
                                <th>Tunai Diterima</th>
                                <th>Hak Teknisi</th>
                                <th>PPN 10% (Setor)</th>
                                <th>Status</th>
                                <th class="text-end">Aksi</th>
                            </tr>
                        </thead>
                        <tbody>
                            @foreach($remittances as $item)
                                <tr>
                                    <td>
                                        <div class="fw-semibold">{{ $item->invoice?->invoice_number ?? '#' . $item->invoice_id }}</div>
                                        <small class="text-muted d-block">{{ $item->booking?->service?->name ?? 'Layanan' }} &bull; {{ $item->booking?->customer?->name ?? 'Pelanggan' }}</small>
                                        @if($item->status === 'rejected' && $item->rejection_reason)
                                            <small class="text-danger d-block mt-1">
                                                <i class="bi bi-exclamation-circle me-1"></i>Ditolak: {{ $item->rejection_reason }}
                                            </small>
                                        @endif
                                    </td>
                                    <td>Rp {{ number_format((float) $item->cash_received, 0, ',', '.') }}</td>
                                    <td class="text-success fw-semibold">Rp {{ number_format((float) $item->service_subtotal, 0, ',', '.') }}</td>
                                    <td>
                                        <strong class="text-warning">Rp {{ number_format((float) $item->tax_amount, 0, ',', '.') }}</strong>
                                        <small class="d-block text-muted">ke {{ $item->destination_channel }} {{ $item->destination_account }}</small>
                                    </td>
                                    <td>
                                        @if($item->status === 'verified')
                                            <span class="badge bg-success">Terverifikasi</span>
                                        @elseif($item->status === 'pending_verification')
                                            <span class="badge bg-info text-dark">Menunggu Verifikasi</span>
                                        @elseif($item->status === 'rejected')
                                            <span class="badge bg-danger">Ditolak</span>
                                        @else
                                            <span class="badge bg-warning text-dark">Belum Disetor</span>
                                        @endif
                                    </td>
                                    <td class="text-end">
                                        @if(in_array($item->status, ['unpaid', 'rejected'], true))
                                            <button
                                                type="button"
                                                class="btn btn-sm btn-primary"
                                                data-bs-toggle="modal"
                                                data-bs-target="#submitPpnModal{{ $item->id }}"
                                            >
                                                <i class="bi bi-upload me-1"></i>{{ $item->status === 'rejected' ? 'Upload Ulang' : 'Setor PPN' }}
                                            </button>
                                        @elseif($item->transfer_proof)
                                            <a href="{{ asset('storage/' . $item->transfer_proof) }}" target="_blank" class="btn btn-sm btn-outline-primary">
                                                <i class="bi bi-image me-1"></i>Lihat Bukti
                                            </a>
                                        @endif
                                    </td>
                                </tr>

                                @if(in_array($item->status, ['unpaid', 'rejected'], true))
                                    <div class="modal fade" id="submitPpnModal{{ $item->id }}" tabindex="-1" aria-hidden="true">
                                        <div class="modal-dialog modal-dialog-centered">
                                            <div class="modal-content" style="background: var(--bg-surface); border: 1px solid var(--border);">
                                                <div class="modal-header" style="border-bottom: 1px solid var(--border);">
                                                    <h5 class="modal-title fw-bold">
                                                        <i class="bi bi-send-check me-1 text-primary"></i>Setor PPN {{ $item->invoice?->invoice_number }}
                                                    </h5>
                                                    <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
                                                </div>
                                                <form action="{{ route('technician.tax-remittances.submit', $item) }}" method="POST" enctype="multipart/form-data">
                                                    @csrf
                                                    <div class="modal-body">
                                                        <div class="p-3 rounded mb-3" style="background: var(--bg-elevated); border: 1px solid var(--border);">
                                                            <div class="d-flex justify-content-between small mb-1">
                                                                <span class="text-muted">Nominal PPN 10%</span>
                                                                <strong class="text-warning">Rp {{ number_format((float) $item->tax_amount, 0, ',', '.') }}</strong>
                                                            </div>
                                                            <div class="d-flex justify-content-between small">
                                                                <span class="text-muted">Tujuan Transfer</span>
                                                                <strong>{{ $adminChannel }} {{ $adminAccount }}</strong>
                                                            </div>
                                                        </div>

                                                        <div class="mb-3">
                                                            <label class="form-label fw-semibold">Bukti Transfer DANA <span class="text-danger">*</span></label>
                                                            <input type="file" name="transfer_proof" class="form-control" accept="image/jpeg,image/jpg,image/png,application/pdf" required>
                                                            <small class="text-muted">Format JPG, PNG, atau PDF (maks. 10MB).</small>
                                                        </div>

                                                        <div class="mb-3">
                                                            <label class="form-label fw-semibold">Nomor Referensi Transaksi (Opsional)</label>
                                                            <input type="text" name="transfer_reference" class="form-control" placeholder="Contoh: ID Transaksi DANA">
                                                        </div>

                                                        <div class="mb-0">
                                                            <label class="form-label fw-semibold">Catatan (Opsional)</label>
                                                            <textarea name="notes" class="form-control" rows="2" placeholder="Catatan tambahan untuk admin..."></textarea>
                                                        </div>
                                                    </div>
                                                    <div class="modal-footer" style="border-top: 1px solid var(--border);">
                                                        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Batal</button>
                                                        <button type="submit" class="btn btn-primary">
                                                            <i class="bi bi-check-circle me-1"></i>Kirim Bukti Setoran
                                                        </button>
                                                    </div>
                                                </form>
                                            </div>
                                        </div>
                                    </div>
                                @endif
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

<script>
    function copyDanaNumber(btn) {
        const number = document.getElementById('adminDanaNumber')?.textContent?.trim() || '0895325943083';
        navigator.clipboard.writeText(number).then(() => {
            const orig = btn.innerHTML;
            btn.innerHTML = '<i class="bi bi-check-lg me-1"></i>Tersalin!';
            setTimeout(() => { btn.innerHTML = orig; }, 1800);
        });
    }
</script>
@endsection
