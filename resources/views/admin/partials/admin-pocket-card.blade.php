<div class="card border-0 shadow-sm mb-4" style="border-left: 4px solid var(--warning, #f59e0b) !important;">
    <div class="card-header bg-transparent d-flex flex-wrap align-items-center justify-content-between gap-2">
        <h2 class="h6 mb-0 fw-bold">
            <i class="bi bi-safe2 me-2 text-warning"></i>Kantong Admin (Total PPN 10% Masuk)
        </h2>
        <span class="badge bg-warning text-dark">Otomatis Non-Cash + Setoran Cash</span>
    </div>
    <div class="card-body">
        <div class="row g-3 align-items-stretch mb-3">
            <!-- Total Saldo Kantong Admin -->
            <div class="col-lg-4">
                <div class="p-3 rounded h-100 d-flex flex-column justify-content-center" style="background: linear-gradient(135deg, rgba(245, 158, 11, 0.16), rgba(37, 99, 235, 0.12)); border: 1px solid var(--border);">
                    <div class="small text-uppercase fw-bold text-muted mb-1">Total Saldo Kantong Admin</div>
                    <div class="fs-2 fw-bold text-warning mb-1">
                        Rp {{ number_format((float) ($adminPocket['total'] ?? 0), 0, ',', '.') }}
                    </div>
                    <small class="text-muted">Akumulasi PPN 10% yang sudah masuk ke Admin JASAKU</small>
                </div>
            </div>

            <!-- Rincian Sumber -->
            <div class="col-lg-8">
                <div class="row g-2 h-100">
                    <div class="col-md-4">
                        <div class="p-3 rounded h-100" style="background: var(--bg-elevated); border: 1px solid var(--border);">
                            <div class="d-flex justify-content-between align-items-center mb-1">
                                <span class="small fw-semibold text-muted">PPN Non-Cash</span>
                                <span class="badge bg-success" style="font-size: 10px;">Otomatis</span>
                            </div>
                            <div class="fs-5 fw-bold text-success">
                                Rp {{ number_format((float) ($adminPocket['non_cash_total'] ?? 0), 0, ',', '.') }}
                            </div>
                            <small class="text-muted">{{ $adminPocket['non_cash_count'] ?? 0 }} transaksi (QRIS / TF / E-Wallet)</small>
                        </div>
                    </div>

                    <div class="col-md-4">
                        <div class="p-3 rounded h-100" style="background: var(--bg-elevated); border: 1px solid var(--border);">
                            <div class="d-flex justify-content-between align-items-center mb-1">
                                <span class="small fw-semibold text-muted">Setoran PPN Cash</span>
                                <span class="badge bg-primary" style="font-size: 10px;">Terverifikasi</span>
                            </div>
                            <div class="fs-5 fw-bold text-primary">
                                Rp {{ number_format((float) ($adminPocket['cash_verified_total'] ?? 0), 0, ',', '.') }}
                            </div>
                            <small class="text-muted">{{ $adminPocket['cash_verified_count'] ?? 0 }} setoran via DANA</small>
                        </div>
                    </div>

                    <div class="col-md-4">
                        <div class="p-3 rounded h-100" style="background: var(--bg-elevated); border: 1px solid var(--border);">
                            <div class="d-flex justify-content-between align-items-center mb-1">
                                <span class="small fw-semibold text-muted">Cash Belum Masuk</span>
                                <span class="badge bg-secondary" style="font-size: 10px;">Tertunda</span>
                            </div>
                            <div class="fs-5 fw-bold text-warning">
                                Rp {{ number_format((float) ($adminPocket['cash_pending_total'] ?? 0), 0, ',', '.') }}
                            </div>
                            <small class="text-muted">
                                {{ $adminPocket['cash_pending_count'] ?? 0 }} menunggu setoran teknisi
                                @if(!request()->routeIs('admin.tax-remittances.*'))
                                    &bull; <a href="{{ route('admin.tax-remittances.index') }}" class="text-decoration-none">Cek</a>
                                @endif
                            </small>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Ringkasan Periode Kantong Admin -->
        <div class="row g-2 pt-3 border-top" style="border-color: var(--border) !important;">
            <div class="col-md-4">
                <div class="d-flex justify-content-between align-items-center px-3 py-2 rounded" style="background: var(--bg-elevated);">
                    <span class="small text-muted">Masuk Minggu Ini</span>
                    <strong class="text-info">Rp {{ number_format((float) ($adminPocket['weekly'] ?? 0), 0, ',', '.') }}</strong>
                </div>
            </div>
            <div class="col-md-4">
                <div class="d-flex justify-content-between align-items-center px-3 py-2 rounded" style="background: var(--bg-elevated);">
                    <span class="small text-muted">Masuk Bulan Ini</span>
                    <strong class="text-primary">Rp {{ number_format((float) ($adminPocket['monthly'] ?? 0), 0, ',', '.') }}</strong>
                </div>
            </div>
            <div class="col-md-4">
                <div class="d-flex justify-content-between align-items-center px-3 py-2 rounded" style="background: var(--bg-elevated);">
                    <span class="small text-muted">Masuk Tahun Ini</span>
                    <strong class="text-success">Rp {{ number_format((float) ($adminPocket['yearly'] ?? 0), 0, ',', '.') }}</strong>
                </div>
            </div>
        </div>
    </div>
</div>
