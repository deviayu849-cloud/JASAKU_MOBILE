@extends('layouts.app')

@section('title', 'Checkout Pembayaran')
@section('page-title', 'Checkout Pembayaran')

@section('content')
@php
    $subtotalVal = (float) $invoice->subtotal;
    $taxVal = (float) $invoice->tax;
    $paidVal = (float) $paidAmount;
    $remainingVal = (float) $remainingAmount;
    $cashRemainingVal = (float) ($cashRemainingAmount ?? max(0, $subtotalVal - $paidVal));
@endphp

<div class="container-fluid">
    <div class="page-title mb-4">
        <div class="page-title-icon"><i class="bi bi-credit-card"></i></div>
        <div>
            <h1 class="h3 mb-1">Checkout Pembayaran</h1>
            <p class="text-muted small mb-0">Periksa detail tagihan dan pilih metode pembayaran yang Anda inginkan.</p>
        </div>
    </div>

    <div class="row g-4 align-items-start">
        <!-- Main Column -->
        <div class="col-lg-8">
            <!-- Step 1: Review Order -->
            <div class="card border-0 shadow-sm mb-4">
                <div class="card-header bg-transparent d-flex align-items-center justify-content-between">
                    <h2 class="h6 mb-0 fw-bold">
                        <i class="bi bi-receipt me-2 text-primary"></i>1. Periksa Pesanan
                    </h2>
                    @if($invoice->status === 'paid')
                        <span class="badge bg-success">Sudah Dibayar</span>
                    @elseif(!empty($pendingPayment))
                        <span class="badge bg-info text-dark">Menunggu Verifikasi</span>
                    @elseif($invoice->status === 'overdue')
                        <span class="badge bg-danger">Jatuh Tempo</span>
                    @else
                        <span class="badge bg-warning text-dark">Belum Dibayar</span>
                    @endif
                </div>
                <div class="card-body">
                    <div class="co-invoice-box">
                        <div class="co-invoice-row">
                            <span class="co-label">Nomor Invoice</span>
                            <span class="co-value fw-semibold">{{ $invoice->invoice_number }}</span>
                        </div>
                        <div class="co-invoice-row">
                            <span class="co-label">Layanan</span>
                            <span class="co-value">{{ $invoice->booking->service->name ?? 'Layanan' }}</span>
                        </div>
                        <div class="co-invoice-row">
                            <span class="co-label">Teknisi</span>
                            <span class="co-value">{{ $invoice->booking->technician?->name ?? '-' }}</span>
                        </div>
                        <div class="co-invoice-row">
                            <span class="co-label">Tanggal Layanan</span>
                            <span class="co-value">{{ $invoice->booking->scheduled_date?->format('d/m/Y H:i') ?? '-' }}</span>
                        </div>
                        <div class="co-invoice-row mb-0 pb-0 border-0">
                            <span class="co-label">Batas Pembayaran</span>
                            <span class="co-value">{{ $invoice->due_date?->format('d/m/Y') ?? '-' }}</span>
                        </div>
                    </div>

                    @if($paidVal > 0)
                        <div class="alert alert-info small mt-3 mb-0">
                            <i class="bi bi-info-circle me-1"></i>
                            Anda sudah membayar <strong>Rp {{ number_format($paidVal, 0, ',', '.') }}</strong> sebelumnya.
                            Sisa tagihan: <strong>Rp {{ number_format($remainingVal, 0, ',', '.') }}</strong>.
                        </div>
                    @endif
                </div>
            </div>

            <!-- Step 2: Select Payment Method / Status -->
            <div class="card border-0 shadow-sm">
                <div class="card-header bg-transparent">
                    <h2 class="h6 mb-0 fw-bold">
                        <i class="bi bi-wallet2 me-2 text-primary"></i>2. Status &amp; Metode Pembayaran
                    </h2>
                </div>
                <div class="card-body">
                    @if($invoice->status === 'paid')
                        <div class="co-notice-box success mb-4">
                            <i class="bi bi-check-circle-fill fs-4"></i>
                            <div>
                                <div class="fw-bold mb-1">Pembayaran Berhasil &amp; Invoice Sudah Lunas</div>
                                <div class="small text-muted">
                                    Terima kasih! Pembayaran untuk invoice <strong>{{ $invoice->invoice_number }}</strong> telah tercatat lunas
                                    @if($invoice->paid_date)
                                        pada {{ $invoice->paid_date->format('d/m/Y H:i') }}
                                    @endif.
                                </div>
                            </div>
                        </div>

                        @if(!empty($approvedPayment))
                            @php
                                $paidMethodLabels = [
                                    'cash' => 'Tunai ke Teknisi',
                                    'qris' => 'QRIS',
                                    'bank_transfer' => 'Transfer Bank',
                                    'e_wallet' => 'E-Wallet',
                                    'credit_card' => 'Kartu Kredit',
                                    'check' => 'Cek',
                                ];
                            @endphp
                            <div class="co-invoice-box mb-4">
                                <div class="co-invoice-row">
                                    <span class="co-label">Metode Pembayaran</span>
                                    <span class="co-value fw-semibold">{{ $paidMethodLabels[$approvedPayment->payment_method] ?? ucfirst($approvedPayment->payment_method) }}</span>
                                </div>
                                <div class="co-invoice-row">
                                    <span class="co-label">Nominal Dibayar</span>
                                    <span class="co-value fw-semibold text-success">Rp {{ number_format((float) $approvedPayment->amount, 0, ',', '.') }}</span>
                                </div>
                                @if($approvedPayment->payment_proof)
                                    <div class="co-invoice-row mb-0 pb-0 border-0 align-items-start">
                                        <span class="co-label">Bukti Foto</span>
                                        <div class="text-end">
                                            <a href="{{ asset('storage/' . $approvedPayment->payment_proof) }}" target="_blank" class="btn btn-sm btn-outline-primary">
                                                <i class="bi bi-image me-1"></i>Lihat Bukti Foto
                                            </a>
                                        </div>
                                    </div>
                                @endif
                            </div>
                        @endif

                        <div class="d-flex flex-wrap gap-2">
                            @if(!empty($approvedPayment))
                                <a href="{{ route('customer.payment.receipt', $approvedPayment) }}" class="btn btn-primary">
                                    <i class="bi bi-receipt me-1"></i>Lihat Kwitansi
                                </a>
                            @endif
                            <a href="{{ route('customer.invoice.show', $invoice) }}" class="btn btn-outline-secondary">
                                <i class="bi bi-arrow-left me-1"></i>Kembali ke Invoice
                            </a>
                        </div>
                    @elseif(!empty($pendingPayment))
                        @php
                            $pendingMethodLabels = [
                                'cash' => 'Tunai ke Teknisi',
                                'qris' => 'QRIS',
                                'bank_transfer' => 'Transfer Bank',
                                'e_wallet' => 'E-Wallet',
                                'credit_card' => 'Kartu Kredit',
                                'check' => 'Cek',
                            ];
                            $pendingMethodLabel = $pendingMethodLabels[$pendingPayment->payment_method] ?? ucfirst($pendingPayment->payment_method);
                        @endphp

                        <div class="co-notice-box info mb-4">
                            <i class="bi bi-hourglass-split fs-4"></i>
                            <div>
                                <div class="fw-bold mb-1">Pembayaran Sudah Dikirim — Menunggu Verifikasi Admin</div>
                                <div class="small text-muted">
                                    Anda tidak perlu membayar ulang. Admin akan segera mengonfirmasi pembayaran Anda dan mengubah status invoice menjadi <strong>Lunas</strong>.
                                </div>
                            </div>
                        </div>

                        <div class="co-invoice-box mb-4">
                            <div class="co-invoice-row">
                                <span class="co-label">Metode Pembayaran</span>
                                <span class="co-value fw-semibold">{{ $pendingMethodLabel }}</span>
                            </div>
                            <div class="co-invoice-row">
                                <span class="co-label">Jumlah Diajukan</span>
                                <span class="co-value fw-semibold text-primary">Rp {{ number_format((float) $pendingPayment->amount, 0, ',', '.') }}</span>
                            </div>
                            <div class="co-invoice-row">
                                <span class="co-label">Waktu Pengajuan</span>
                                <span class="co-value">{{ ($pendingPayment->submitted_date ?? $pendingPayment->created_at)?->format('d/m/Y H:i') ?? '-' }}</span>
                            </div>
                            <div class="co-invoice-row mb-0 pb-0 border-0">
                                <span class="co-label">Status</span>
                                <span class="co-value"><span class="badge bg-warning text-dark">Menunggu Verifikasi Admin</span></span>
                            </div>
                        </div>

                        <div class="d-flex flex-wrap gap-2">
                            <a href="{{ route('customer.payment.progress', $pendingPayment) }}" class="btn btn-primary">
                                <i class="bi bi-clock-history me-1"></i>Lihat Status Pembayaran
                            </a>
                            <a href="{{ route('customer.invoice.index') }}" class="btn btn-outline-secondary">
                                <i class="bi bi-file-earmark-text me-1"></i>Invoice Saya
                            </a>
                            @if($pendingPayment->payment_gateway !== 'midtrans')
                                <form action="{{ route('customer.payment.cancel', $pendingPayment) }}" method="POST" class="ms-auto" onsubmit="return confirm('Batalkan pengajuan pembayaran ini agar bisa memilih metode lain?')">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit" class="btn btn-outline-danger">
                                        <i class="bi bi-x-circle me-1"></i>Batalkan &amp; Ganti Metode
                                    </button>
                                </form>
                            @endif
                        </div>
                    @else
                    <form id="checkoutForm" action="{{ route('customer.payment.submit', $invoice) }}" method="POST" enctype="multipart/form-data">
                        @csrf

                        <div class="co-method-grid mb-4">
                            <!-- QRIS -->
                            <label class="co-method-card">
                                <input type="radio" name="payment_method" value="qris" required>
                                <span class="co-method-icon qris"><i class="bi bi-qr-code-scan"></i></span>
                                <span class="co-method-body">
                                    <strong>QRIS</strong>
                                    <small>{{ $midtransQrisReady ? 'QR dinamis, verifikasi otomatis' : 'Scan QRIS & upload bukti bayar' }}</small>
                                </span>
                                <span class="co-method-check"><i class="bi bi-check-circle-fill"></i></span>
                            </label>

                            <!-- Cash -->
                            <label class="co-method-card">
                                <input type="radio" name="payment_method" value="cash" required>
                                <span class="co-method-icon cash"><i class="bi bi-cash-coin"></i></span>
                                <span class="co-method-body">
                                    <strong>Tunai ke Teknisi</strong>
                                    <small>Bayar langsung (termasuk PPN 10%)</small>
                                </span>
                                <span class="co-method-check"><i class="bi bi-check-circle-fill"></i></span>
                            </label>

                            <!-- Bank Transfer -->
                            <label class="co-method-card">
                                <input type="radio" name="payment_method" value="bank_transfer" required>
                                <span class="co-method-icon bank"><i class="bi bi-bank"></i></span>
                                <span class="co-method-body">
                                    <strong>Transfer Bank</strong>
                                    <small>BCA, Mandiri, BNI</small>
                                </span>
                                <span class="co-method-check"><i class="bi bi-check-circle-fill"></i></span>
                            </label>

                            <!-- E-Wallet -->
                            <label class="co-method-card">
                                <input type="radio" name="payment_method" value="e_wallet" required>
                                <span class="co-method-icon ewallet"><i class="bi bi-phone"></i></span>
                                <span class="co-method-body">
                                    <strong>E-Wallet</strong>
                                    <small>GoPay, OVO, DANA, LinkAja</small>
                                </span>
                                <span class="co-method-check"><i class="bi bi-check-circle-fill"></i></span>
                            </label>
                        </div>

                        <!-- Amount Input -->
                        <div class="mb-4">
                            <label for="amount" class="form-label fw-semibold">Jumlah Pembayaran <span class="text-danger">*</span></label>
                            <div class="input-group">
                                <span class="input-group-text">Rp</span>
                                <input
                                    type="number"
                                    class="form-control fw-semibold @error('amount') is-invalid @enderror"
                                    id="amount"
                                    name="amount"
                                    value="{{ (int) old('amount', $remainingVal) }}"
                                    min="1"
                                    max="{{ (int) $remainingVal }}"
                                    step="1"
                                    required
                                >
                            </div>
                            <small class="text-muted d-block mt-1" id="amountHint">
                                Maksimal: Rp {{ number_format($remainingVal, 0, ',', '.') }}
                            </small>
                            @error('amount')
                                <div class="invalid-feedback d-block">{{ $message }}</div>
                            @enderror
                        </div>

                        <!-- Dynamic Payment Details -->
                        <div id="paymentDetails"></div>

                        <!-- Manual Proof & Reference Fields (for static QRIS & Bank Transfer) -->
                        <div id="manualUploadFields" class="mb-4" style="display: none;">
                            <div class="co-upload-box">
                                <div class="mb-3" id="manualRefGroup">
                                    <label for="manual_reference_number" class="form-label fw-semibold" id="manualRefLabel">
                                        Nomor Referensi / RRN (Opsional)
                                    </label>
                                    <input
                                        type="text"
                                        class="form-control @error('reference_number') is-invalid @enderror"
                                        id="manual_reference_number"
                                        name="reference_number"
                                        value="{{ old('reference_number') }}"
                                        placeholder="Contoh: Nomor referensi transfer atau RRN QRIS"
                                        disabled
                                    >
                                    @error('reference_number')
                                        <div class="invalid-feedback d-block">{{ $message }}</div>
                                    @enderror
                                </div>

                                <div class="mb-0">
                                    <label for="manual_payment_proof" class="form-label fw-semibold" id="manualProofLabel">
                                        Upload Bukti Pembayaran <span class="text-danger">*</span>
                                    </label>
                                    <input
                                        type="file"
                                        class="form-control @error('payment_proof') is-invalid @enderror"
                                        id="manual_payment_proof"
                                        name="payment_proof"
                                        accept="image/jpeg,image/jpg,image/png,application/pdf"
                                        disabled
                                    >
                                    <small class="text-muted d-block mt-1">
                                        Format JPG, PNG, atau PDF. Unggah screenshot transaksi berhasil Anda.
                                    </small>
                                    @error('payment_proof')
                                        <div class="invalid-feedback d-block">{{ $message }}</div>
                                    @enderror
                                    <div class="mt-3">
                                        <img id="proofPreviewImg" src="" alt="Preview Bukti Pembayaran" style="display: none; max-width: 100%; max-height: 220px; border-radius: 10px; border: 1px solid var(--border);">
                                    </div>
                                </div>
                            </div>
                        </div>

                        <!-- Buyer Protection -->
                        <div class="co-notice-box success mb-4">
                            <i class="bi bi-shield-check fs-5"></i>
                            <div>
                                <div class="fw-semibold small">Perlindungan Transaksi JASAKU</div>
                                <div class="small text-muted">Setiap transaksi tercatat rapi di riwayat invoice dan diverifikasi secara transparan.</div>
                            </div>
                        </div>

                        <!-- Submit & Back -->
                        <div class="d-flex flex-wrap gap-2">
                            <button type="submit" class="btn btn-primary flex-grow-1 py-2 fw-semibold" id="submitBtn" disabled>
                                <i class="bi bi-check-circle me-1"></i>Lanjutkan Pembayaran
                            </button>
                            <a href="{{ route('customer.invoice.show', $invoice) }}" class="btn btn-outline-secondary py-2">
                                <i class="bi bi-arrow-left me-1"></i>Kembali
                            </a>
                        </div>
                    </form>
                    @endif
                </div>
            </div>
        </div>

        <!-- Sticky Summary Column -->
        <div class="col-lg-4">
            <div class="card border-0 shadow-sm co-summary-sticky">
                <div class="card-header bg-transparent">
                    <h2 class="h6 mb-0 fw-bold">
                        <i class="bi bi-calculator me-2 text-primary"></i>Ringkasan Pesanan
                    </h2>
                </div>
                <div class="card-body">
                    <div class="co-summary-row">
                        <span class="co-label">Subtotal Layanan</span>
                        <span class="co-value">Rp {{ number_format($subtotalVal, 0, ',', '.') }}</span>
                    </div>

                    <div class="co-summary-row">
                        <span class="co-label">
                            Pajak (PPN 10%)
                            <span id="cashFreeBadge" class="badge bg-success ms-1" style="display: none; font-size: 10px;">Bebas PPN</span>
                        </span>
                        <span class="co-value" id="taxDisplay">Rp {{ number_format($taxVal, 0, ',', '.') }}</span>
                    </div>

                    @if($paidVal > 0)
                        <div class="co-summary-row">
                            <span class="co-label">Sudah Dibayar</span>
                            <span class="co-value text-success">- Rp {{ number_format($paidVal, 0, ',', '.') }}</span>
                        </div>
                    @endif

                    <div class="co-summary-total">
                        <span>Total Bayar</span>
                        <span id="totalDisplay">Rp {{ number_format($remainingVal, 0, ',', '.') }}</span>
                    </div>

                    <div class="co-notice-box info mt-3 mb-0" id="taxInfoNote">
                        <i class="bi bi-info-circle"></i>
                        <div class="small" id="taxInfoText">
                            PPN 10% berlaku untuk semua metode pembayaran. Untuk pembayaran tunai, PPN 10% akan disetorkan oleh teknisi ke Admin JASAKU.
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</div>

<style>
    .co-invoice-box {
        background: var(--bg-elevated);
        border: 1px solid var(--border);
        border-radius: var(--radius-md);
        padding: 14px 16px;
    }

    .co-invoice-row {
        display: flex;
        justify-content: space-between;
        align-items: center;
        gap: 12px;
        padding: 8px 0;
        border-bottom: 1px solid var(--border);
        font-size: 13.5px;
    }

    .co-invoice-row:first-child {
        padding-top: 0;
    }

    .co-label {
        color: var(--text-secondary);
        font-size: 13px;
    }

    .co-value {
        color: var(--text-primary);
        text-align: right;
        font-weight: 500;
    }

    .co-method-grid {
        display: grid;
        grid-template-columns: repeat(2, 1fr);
        gap: 12px;
    }

    @media (max-width: 576px) {
        .co-method-grid {
            grid-template-columns: 1fr;
        }
    }

    .co-method-card {
        position: relative;
        display: flex;
        align-items: center;
        gap: 12px;
        padding: 14px;
        margin: 0;
        border-radius: var(--radius-md);
        background: var(--bg-elevated);
        border: 1.5px solid var(--border);
        cursor: pointer;
        transition: var(--tr);
        user-select: none;
    }

    .co-method-card input[type="radio"] {
        position: absolute;
        opacity: 0;
        pointer-events: none;
    }

    .co-method-card:hover {
        border-color: var(--blue-400);
        transform: translateY(-1px);
    }

    .co-method-card.active {
        border-color: var(--blue-500);
        background: rgba(37, 99, 235, 0.12);
        box-shadow: 0 0 0 3px rgba(37, 99, 235, 0.18);
    }

    .co-method-icon {
        width: 40px;
        height: 40px;
        border-radius: 10px;
        display: flex;
        align-items: center;
        justify-content: center;
        color: #ffffff;
        font-size: 18px;
        flex-shrink: 0;
    }

    .co-method-icon.qris { background: linear-gradient(135deg, #dc2626, #ef4444); }
    .co-method-icon.cash { background: linear-gradient(135deg, #059669, #10b981); }
    .co-method-icon.bank { background: linear-gradient(135deg, #2563eb, #3b82f6); }
    .co-method-icon.ewallet { background: linear-gradient(135deg, #7c3aed, #8b5cf6); }

    .co-method-body {
        flex: 1;
        min-width: 0;
    }

    .co-method-body strong {
        display: block;
        color: var(--text-primary);
        font-size: 13.5px;
        line-height: 1.25;
    }

    .co-method-body small {
        display: block;
        color: var(--text-secondary);
        font-size: 11.5px;
        margin-top: 2px;
    }

    .co-method-check {
        color: var(--blue-400);
        font-size: 18px;
        opacity: 0;
        transition: opacity 0.15s ease;
    }

    .co-method-card.active .co-method-check {
        opacity: 1;
    }

    .co-upload-box {
        background: var(--bg-elevated);
        border: 1px solid var(--border);
        border-radius: var(--radius-md);
        padding: 16px;
    }

    .co-notice-box {
        display: flex;
        align-items: flex-start;
        gap: 10px;
        padding: 12px 14px;
        border-radius: var(--radius-md);
        border: 1px solid var(--border);
        background: var(--bg-elevated);
        color: var(--text-primary);
    }

    .co-notice-box.info {
        border-left: 3px solid var(--blue-500);
        background: rgba(37, 99, 235, 0.08);
    }

    .co-notice-box.info > i {
        color: var(--blue-400);
    }

    .co-notice-box.success {
        border-left: 3px solid var(--success);
        background: rgba(16, 185, 129, 0.08);
    }

    .co-notice-box.success > i {
        color: var(--success);
    }

    .co-summary-sticky {
        position: sticky;
        top: 84px;
    }

    .co-summary-row {
        display: flex;
        justify-content: space-between;
        align-items: center;
        padding: 10px 0;
        border-bottom: 1px solid var(--border);
        font-size: 13.5px;
    }

    .co-summary-total {
        display: flex;
        justify-content: space-between;
        align-items: center;
        padding-top: 14px;
        margin-top: 4px;
        font-size: 17px;
        font-weight: 700;
        color: var(--blue-400);
    }

    .co-bank-grid {
        display: grid;
        grid-template-columns: repeat(3, 1fr);
        gap: 10px;
        margin-top: 12px;
    }

    @media (max-width: 768px) {
        .co-bank-grid {
            grid-template-columns: 1fr;
        }
    }

    .co-bank-item {
        background: var(--bg-elevated);
        border: 1px solid var(--border);
        border-radius: var(--radius-md);
        padding: 12px;
        text-align: center;
    }

    .co-bank-item .bank-title {
        font-weight: 700;
        font-size: 13px;
        color: var(--text-primary);
    }

    .co-bank-item .bank-rek {
        font-family: monospace;
        font-size: 12.5px;
        color: var(--blue-400);
        margin: 6px 0;
    }

    .co-qris-frame {
        display: inline-block;
        padding: 14px;
        background: #ffffff;
        border-radius: 14px;
        border: 1px solid #cbd5e1;
        box-shadow: 0 6px 20px rgba(0, 0, 0, 0.15);
    }
</style>

<script>
(function () {
    const submitBtn = document.getElementById('submitBtn');
    const amountInput = document.getElementById('amount');
    const amountHint = document.getElementById('amountHint');
    const totalDisplay = document.getElementById('totalDisplay');
    const taxDisplay = document.getElementById('taxDisplay');
    const cashFreeBadge = document.getElementById('cashFreeBadge');
    const taxInfoText = document.getElementById('taxInfoText');
    const paymentDetails = document.getElementById('paymentDetails');
    const manualUploadFields = document.getElementById('manualUploadFields');
    const manualRefGroup = document.getElementById('manualRefGroup');
    const manualProofInput = document.getElementById('manual_payment_proof');
    const manualRefInput = document.getElementById('manual_reference_number');
    const manualRefLabel = document.getElementById('manualRefLabel');
    const manualProofLabel = document.getElementById('manualProofLabel');
    const proofPreviewImg = document.getElementById('proofPreviewImg');

    const baseTax = {{ (int) round($taxVal) }};
    const standardMax = {{ (int) round($remainingVal) }};
    const cashMax = {{ (int) round($cashRemainingVal) }};
    const midtransQrisReady = @json($midtransQrisReady);
    const qrisImageUrl = @json($qrisImageUrl);

    let activeMax = standardMax;

    function formatRp(val) {
        return 'Rp ' + (parseInt(val, 10) || 0).toLocaleString('id-ID');
    }

    function updateDisplayedTotals() {
        const current = parseInt(amountInput.value, 10);
        const shown = isNaN(current) ? activeMax : current;

        if (totalDisplay) {
            totalDisplay.textContent = formatRp(shown);
        }
        const qrisAmountDisplay = document.getElementById('qrisAmountDisplay');
        if (qrisAmountDisplay) {
            qrisAmountDisplay.textContent = formatRp(shown);
        }
        checkFormValidity();
    }

    function checkFormValidity() {
        const methodSelected = document.querySelector('input[name="payment_method"]:checked') !== null;
        const val = parseInt(amountInput.value, 10) || 0;
        if (submitBtn) {
            submitBtn.disabled = !(methodSelected && val > 0);
        }
    }

    window.selectPaymentMethod = function (method) {
        const radio = document.querySelector(`input[name="payment_method"][value="${method}"]`);
        if (!radio) return;

        radio.checked = true;
        document.querySelectorAll('.co-method-card').forEach(el => el.classList.remove('active'));
        radio.closest('.co-method-card')?.classList.add('active');

        const isCash = method === 'cash';
        activeMax = standardMax;

        if (amountInput) {
            amountInput.max = activeMax;
            amountInput.value = activeMax;
        }
        if (amountHint) {
            amountHint.textContent = `Maksimal tagihan (termasuk PPN 10%): ${formatRp(standardMax)}`;
        }
        if (taxDisplay) {
            taxDisplay.textContent = formatRp(baseTax);
        }
        if (cashFreeBadge) {
            cashFreeBadge.style.display = 'none';
        }
        if (taxInfoText) {
            taxInfoText.innerHTML = isCash
                ? 'Untuk pembayaran <strong>Tunai ke Teknisi</strong>, PPN 10% tetap termasuk dalam total tagihan dan akan disetorkan oleh teknisi ke DANA Admin JASAKU.'
                : 'PPN 10% berlaku untuk semua transaksi dan dikelola oleh perusahaan (JASAKU).';
        }

        renderPaymentDetails(method);
        updateDisplayedTotals();
    };

    function renderPaymentDetails(method) {
        if (!paymentDetails) return;
        paymentDetails.innerHTML = '';

        const isMidtransGateway = midtransQrisReady && ['qris', 'e_wallet', 'credit_card'].includes(method);
        const showManualUpload = !isMidtransGateway && method !== 'cash';
        const showRefInput = showManualUpload && method !== 'cash';

        if (manualUploadFields) {
            manualUploadFields.style.display = showManualUpload ? 'block' : 'none';
        }
        if (manualRefGroup) {
            manualRefGroup.style.display = showRefInput ? 'block' : 'none';
        }
        if (manualProofInput) {
            manualProofInput.disabled = !showManualUpload;
            manualProofInput.required = showManualUpload;
        }
        if (manualRefInput) {
            manualRefInput.disabled = !showRefInput;
            manualRefInput.required = false;
        }
        if (manualRefLabel) {
            manualRefLabel.innerHTML = method === 'bank_transfer'
                ? 'Nomor Referensi Transfer (Opsional)'
                : 'Nomor Referensi / ID Transaksi (Opsional)';
        }
        if (manualProofLabel) {
            const proofLabels = {
                cash: 'Upload Bukti Foto Pembayaran Tunai <span class="text-danger">*</span>',
                qris: 'Upload Bukti Foto Pembayaran QRIS <span class="text-danger">*</span>',
                bank_transfer: 'Upload Bukti Foto Transfer Bank <span class="text-danger">*</span>',
                e_wallet: 'Upload Bukti Foto Pembayaran E-Wallet <span class="text-danger">*</span>',
            };
            manualProofLabel.innerHTML = proofLabels[method] || 'Upload Bukti Foto Pembayaran <span class="text-danger">*</span>';
        }

        if (method === 'qris') {
            if (midtransQrisReady) {
                paymentDetails.innerHTML = `
                    <div class="co-notice-box info mb-4">
                        <i class="bi bi-qr-code-scan fs-5"></i>
                        <div class="small">
                            <strong>QRIS Otomatis Midtrans:</strong> Anda akan diarahkan ke halaman QRIS Midtrans sesuai nominal tagihan. Status invoice akan otomatis menjadi lunas setelah pembayaran berhasil.
                        </div>
                    </div>
                `;
            } else {
                paymentDetails.innerHTML = `
                    <div class="co-upload-box mb-3 text-center">
                        <div class="small text-muted mb-3">
                            Scan kode QRIS di bawah dengan e-wallet atau mobile banking Anda, masukkan nominal
                            <strong class="text-primary" id="qrisAmountDisplay">${formatRp(activeMax)}</strong>,
                            lalu unggah bukti foto pembayaran di bawah agar langsung tercatat <strong>Lunas</strong>.
                        </div>
                        <div class="co-qris-frame mb-3">
                            <img src="${qrisImageUrl}" alt="QRIS JASAKU" style="max-width: 230px; width: 100%; height: auto; display: block; border-radius: 8px;">
                        </div>
                        <div>
                            <a href="${qrisImageUrl}" download="QRIS-JASAKU" class="btn btn-sm btn-outline-primary">
                                <i class="bi bi-download me-1"></i>Unduh Gambar QRIS
                            </a>
                        </div>
                    </div>
                `;
            }
        } else if (method === 'cash') {
            paymentDetails.innerHTML = `
                <div class="co-notice-box success mb-3">
                    <i class="bi bi-cash-coin fs-5"></i>
                    <div class="small">
                        <strong>Bayar Tunai ke Teknisi (Termasuk PPN 10%):</strong><br>
                        Serahkan uang tunai sebesar <strong>${formatRp(standardMax)}</strong> langsung kepada teknisi. Tidak perlu mengunggah bukti foto — pembayaran akan tercatat <strong>menunggu konfirmasi admin</strong>, dan PPN 10% akan disetorkan oleh teknisi ke Admin JASAKU.
                    </div>
                </div>
            `;
        } else if (method === 'bank_transfer') {
            paymentDetails.innerHTML = `
                <div class="co-upload-box mb-3">
                    <div class="small text-muted">
                        Transfer sesuai total tagihan ke salah satu rekening resmi <strong>PT JASAKU</strong> berikut, lalu unggah bukti foto transfer di bawah agar langsung tercatat <strong>Lunas</strong>:
                    </div>
                    <div class="co-bank-grid">
                        <div class="co-bank-item">
                            <div class="bank-title">Bank BCA</div>
                            <div class="bank-rek">123 456 7890</div>
                            <button type="button" class="btn btn-sm btn-outline-primary py-0 px-2" onclick="copyToClipboard('1234567890', this)">Salin</button>
                        </div>
                        <div class="co-bank-item">
                            <div class="bank-title">Bank Mandiri</div>
                            <div class="bank-rek">987 654 3210</div>
                            <button type="button" class="btn btn-sm btn-outline-primary py-0 px-2" onclick="copyToClipboard('9876543210', this)">Salin</button>
                        </div>
                        <div class="co-bank-item">
                            <div class="bank-title">Bank BNI</div>
                            <div class="bank-rek">246 813 5790</div>
                            <button type="button" class="btn btn-sm btn-outline-primary py-0 px-2" onclick="copyToClipboard('2468135790', this)">Salin</button>
                        </div>
                    </div>
                </div>
            `;
        } else if (method === 'e_wallet') {
            if (midtransQrisReady) {
                paymentDetails.innerHTML = `
                    <div class="co-notice-box info mb-4">
                        <i class="bi bi-phone fs-5"></i>
                        <div class="small">
                            <strong>Pembayaran E-Wallet:</strong> Anda akan diarahkan ke gateway pembayaran untuk menyelesaikan transaksi dengan GoPay, OVO, DANA, atau LinkAja.
                        </div>
                    </div>
                `;
            } else {
                paymentDetails.innerHTML = `
                    <div class="co-upload-box mb-3">
                        <div class="small text-muted mb-2">
                            Transfer via <strong>DANA / OVO / GoPay</strong> ke nomor Admin JASAKU berikut, lalu unggah bukti foto pembayaran di bawah agar langsung tercatat <strong>Lunas</strong>:
                        </div>
                        <div class="d-flex align-items-center justify-content-between p-2 rounded" style="background: var(--bg-surface); border: 1px solid var(--border);">
                            <div>
                                <div class="fw-bold small">DANA Admin JASAKU</div>
                                <div class="font-monospace text-primary">0895325943083</div>
                            </div>
                            <button type="button" class="btn btn-sm btn-outline-primary py-0 px-2" onclick="copyToClipboard('0895325943083', this)">Salin</button>
                        </div>
                    </div>
                `;
            }
        }
    }

    if (amountInput) {
        amountInput.addEventListener('input', function () {
            let val = parseInt(this.value, 10);
            if (!isNaN(val) && val > activeMax) {
                this.value = activeMax;
            }
            updateDisplayedTotals();
        });
    }

    document.querySelectorAll('input[name="payment_method"]').forEach(radio => {
        radio.addEventListener('change', function () {
            window.selectPaymentMethod(this.value);
        });
    });

    if (manualProofInput) {
        manualProofInput.addEventListener('change', function () {
            const file = this.files && this.files[0];
            if (file && file.type.startsWith('image/') && proofPreviewImg) {
                const reader = new FileReader();
                reader.onload = function (e) {
                    proofPreviewImg.src = e.target.result;
                    proofPreviewImg.style.display = 'block';
                };
                reader.readAsDataURL(file);
            } else if (proofPreviewImg) {
                proofPreviewImg.style.display = 'none';
            }
        });
    }

    window.copyToClipboard = function (text, btn) {
        navigator.clipboard.writeText(text).then(() => {
            if (!btn) return;
            const orig = btn.textContent;
            btn.textContent = 'Tersalin!';
            setTimeout(() => { btn.textContent = orig; }, 1600);
        });
    };

    const oldMethod = @json(old('payment_method'));
    if (oldMethod) {
        window.selectPaymentMethod(oldMethod);
    }
})();
</script>
@endsection
