@extends('layouts.app')

@section('title', 'Detail Pemesanan #' . $booking->id)

@section('content')
    <div class="page-title">
        <i class="bi bi-calendar-check"></i>
        <h1>Detail Pemesanan #{{ $booking->id }}</h1>
    </div>

    <div class="row">
        <!-- Main Content -->
        <div class="col-lg-8">
            <!-- Booking Information -->
            <div class="card mb-3">
                <div class="card-header">
                    <h5 class="mb-0"><i class="bi bi-info-circle"></i> Informasi Pemesanan</h5>
                </div>
                <div class="card-body">
                    <div class="row">
                        <div class="col-md-6">
                            <div class="mb-3">
                                <label class="text-muted small">ID Pemesanan</label>
                                <p class="mb-0"><strong>#{{ $booking->id }}</strong></p>
                            </div>
                            <div class="mb-3">
                                <label class="text-muted small">Layanan</label>
                                <p class="mb-0"><strong>{{ $booking->service->name }}</strong></p>
                            </div>
                            <div class="mb-3">
                                <label class="text-muted small">Harga</label>
                                <p class="mb-0"><strong>Rp {{ number_format($booking->total_price, 0, ',', '.') }}</strong></p>
                            </div>
                        </div>
                        <div class="col-md-6">
                            <div class="mb-3">
                                <label class="text-muted small">Tanggal Jadwal</label>
                                <p class="mb-0"><strong>{{ $booking->scheduled_date->format('d/m/Y H:i') }}</strong></p>
                            </div>
                            <div class="mb-3">
                                <label class="text-muted small">Teknisi</label>
                                <p class="mb-0"><strong>{{ $booking->technician?->name ?? '(Belum ditugaskan)' }}</strong></p>
                            </div>
                            <div class="mb-3">
                                <label class="text-muted small">Status</label>
                                <p class="mb-0">
                                    <span class="badge @switch($booking->status)
                                        @case('pending') bg-warning text-dark @break
                                        @case('confirmed') bg-info @break
                                        @case('in_progress') bg-primary @break
                                        @case('completed') bg-success @break
                                        @case('cancelled') bg-danger @break
                                    @endswitch">
                                        {{ ucfirst(str_replace('_', ' ', $booking->status)) }}
                                    </span>
                                </p>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Service Details -->
            <div class="card mb-3">
                <div class="card-header">
                    <h5 class="mb-0"><i class="bi bi-tools"></i> Detail Layanan</h5>
                </div>
                <div class="card-body">
                    <p style="white-space: pre-wrap;">{{ $booking->service->description }}</p>
                </div>
            </div>

            @if($booking->status === 'completed' && $booking->technician)
                <div class="card mb-3">
                    <div class="card-header">
                        <h5 class="mb-0"><i class="bi bi-star"></i> Rating Teknisi</h5>
                    </div>
                    <div class="card-body">
                        @if($booking->rating)
                            <div class="mb-2">
                                <span class="text-warning fs-5">{{ str_repeat('★', $booking->rating->rating) }}</span>
                                <span class="text-muted">({{ $booking->rating->rating }}/5)</span>
                            </div>
                            <p class="mb-0">{{ $booking->rating->review ?: 'Tidak ada ulasan tertulis.' }}</p>
                        @else
                            <p class="text-muted">Layanan sudah selesai. Bagaimana pengalaman Anda dengan {{ $booking->technician->name }}?</p>
                            <form action="{{ route('customer.ratings.store', $booking) }}" method="POST">
                                @csrf
                                <div class="mb-3">
                                    <label for="rating" class="form-label">Beri rating</label>
                                    <select id="rating" name="rating" class="form-select" required>
                                        <option value="">Pilih rating</option>
                                        <option value="5" @selected(old('rating') == 5)>5 - Sangat puas</option>
                                        <option value="4" @selected(old('rating') == 4)>4 - Puas</option>
                                        <option value="3" @selected(old('rating') == 3)>3 - Cukup</option>
                                        <option value="2" @selected(old('rating') == 2)>2 - Kurang puas</option>
                                        <option value="1" @selected(old('rating') == 1)>1 - Tidak puas</option>
                                    </select>
                                    @error('rating')<div class="text-danger small mt-1">{{ $message }}</div>@enderror
                                </div>
                                <div class="mb-3">
                                    <label for="review" class="form-label">Ulasan (opsional)</label>
                                    <textarea id="review" name="review" class="form-control" rows="3" maxlength="1000">{{ old('review') }}</textarea>
                                    @error('review')<div class="text-danger small mt-1">{{ $message }}</div>@enderror
                                </div>
                                <button type="submit" class="btn btn-warning">
                                    <i class="bi bi-star-fill me-1"></i> Kirim Rating
                                </button>
                            </form>
                        @endif
                    </div>
                </div>
            @endif

            <!-- Notes -->
            @if($booking->notes)
                <div class="card mb-3">
                    <div class="card-header">
                        <h5 class="mb-0"><i class="bi bi-chat-left-text"></i> Catatan Anda</h5>
                    </div>
                    <div class="card-body">
                        <p style="white-space: pre-wrap;">{{ $booking->notes }}</p>
                    </div>
                </div>
            @endif

            <!-- Invoice -->
            @if($booking->invoice)
                @php
                    $bookingPendingPayment = $booking->invoice->payments()->pending()->latest('id')->first();
                @endphp
                <div class="card">
                    <div class="card-header">
                        <h5 class="mb-0"><i class="bi bi-receipt"></i> Invoice</h5>
                    </div>
                    <div class="card-body">
                        <div class="row">
                            <div class="col-md-6">
                                <p class="mb-2">
                                    <strong>Nomor Invoice:</strong><br>
                                    {{ $booking->invoice->invoice_number }}
                                </p>
                                <p class="mb-2">
                                    <strong>Status Pembayaran:</strong><br>
                                    @if($booking->invoice->status === 'paid')
                                        <span class="badge bg-success">Lunas</span>
                                    @elseif($bookingPendingPayment)
                                        <span class="badge bg-info text-dark">Menunggu Verifikasi Admin</span>
                                    @elseif($booking->invoice->status === 'overdue')
                                        <span class="badge bg-danger">Jatuh Tempo</span>
                                    @else
                                        <span class="badge bg-warning text-dark">Belum Dibayar</span>
                                    @endif
                                </p>
                            </div>
                            <div class="col-md-6">
                                <p class="mb-2">
                                    <strong>Total:</strong><br>
                                    Rp {{ number_format($booking->invoice->total, 0, ',', '.') }}
                                </p>
                                <p class="mb-0 d-flex flex-wrap gap-2">
                                    @if($booking->invoice->status !== 'paid')
                                        @if($bookingPendingPayment)
                                            <a href="{{ route('customer.payment.progress', $bookingPendingPayment) }}" class="btn btn-sm btn-info text-dark">
                                                <i class="bi bi-hourglass-split"></i> Menunggu Verifikasi
                                            </a>
                                        @else
                                            <a href="{{ route('customer.payment.checkout', $booking->invoice) }}" class="btn btn-sm btn-success">
                                                <i class="bi bi-qr-code-scan"></i> Bayar Sekarang
                                            </a>
                                        @endif
                                    @endif
                                    <a href="{{ route('customer.invoice.show', $booking->invoice) }}" class="btn btn-sm btn-primary">
                                        <i class="bi bi-eye"></i> Lihat Invoice
                                    </a>
                                </p>
                            </div>
                        </div>
                    </div>
                </div>
            @endif
        </div>

        <!-- Sidebar -->
        <div class="col-lg-4">
            <!-- Status Timeline -->
            <div class="card mb-3">
                <div class="card-header">
                    <h6 class="mb-0"><i class="bi bi-hourglass-split"></i> Status Pemesanan</h6>
                </div>
                <div class="card-body">
                    <div class="timeline">
                        <div class="timeline-item @if(in_array($booking->status, ['pending', 'confirmed', 'in_progress', 'completed'])) complete @endif">
                            <div class="timeline-marker"></div>
                            <div class="timeline-content">
                                <strong>Pending</strong><br>
                                <small class="text-muted">Menunggu konfirmasi</small>
                            </div>
                        </div>

                        <div class="timeline-item @if(in_array($booking->status, ['confirmed', 'in_progress', 'completed'])) complete @endif">
                            <div class="timeline-marker"></div>
                            <div class="timeline-content">
                                <strong>Confirmed</strong><br>
                                <small class="text-muted">Sudah dikonfirmasi</small>
                            </div>
                        </div>

                        <div class="timeline-item @if(in_array($booking->status, ['in_progress', 'completed'])) complete @endif">
                            <div class="timeline-marker"></div>
                            <div class="timeline-content">
                                <strong>In Progress</strong><br>
                                <small class="text-muted">Layanan sedang berlangsung</small>
                            </div>
                        </div>

                        <div class="timeline-item @if($booking->status === 'completed') complete @endif">
                            <div class="timeline-marker"></div>
                            <div class="timeline-content">
                                <strong>Completed</strong><br>
                                <small class="text-muted">Layanan selesai</small>
                            </div>
                        </div>
                    </div>

                    <style>
                        .timeline { position: relative; padding-left: 30px; }
                        .timeline::before { content: ''; position: absolute; left: 4px; top: 0; bottom: 0; width: 2px; background: var(--border); }
                        .timeline-item { margin-bottom: 20px; position: relative; }
                        .timeline-item.complete::before { background: var(--success); }
                        .timeline-marker { position: absolute; left: -32px; top: 2px; width: 12px; height: 12px; border-radius: 50%; background: var(--border); border: 2px solid var(--bg-card); }
                        .timeline-item.complete .timeline-marker { background: var(--success); border-color: var(--bg-card); }
                    </style>
                </div>
            </div>

            <!-- Actions -->
            <div class="card mb-3">
                <div class="card-header">
                    <h6 class="mb-0"><i class="bi bi-tools"></i> Aksi</h6>
                </div>
                <div class="card-body d-flex flex-column gap-2">
                    @if($booking->status === 'pending')
                        <a href="{{ route('customer.bookings.edit', $booking) }}" class="btn btn-warning btn-sm">
                            <i class="bi bi-pencil"></i> Edit Pemesanan
                        </a>
                    @endif

                    @if(in_array($booking->status, ['pending', 'confirmed', 'in_progress']))
                        <form action="{{ route('customer.bookings.cancel', $booking) }}" method="POST">
                            @csrf
                            <button type="submit" class="btn btn-danger btn-sm w-100" onclick="return confirm('Batalkan pemesanan ini?')">
                                <i class="bi bi-x-circle"></i> Batalkan Pemesanan
                            </button>
                        </form>
                    @endif

                    @if($booking->invoice && $booking->invoice->status !== 'paid')
                        @if(!empty($bookingPendingPayment))
                            <a href="{{ route('customer.payment.progress', $bookingPendingPayment) }}" class="btn btn-info text-dark btn-sm">
                                <i class="bi bi-hourglass-split"></i> Status Pembayaran
                            </a>
                        @else
                            <a href="{{ route('customer.payment.checkout', $booking->invoice) }}" class="btn btn-success btn-sm">
                                <i class="bi bi-credit-card"></i> Bayar Invoice
                            </a>
                        @endif
                    @endif

                    <a href="{{ route('customer.bookings.index') }}" class="btn btn-secondary btn-sm">
                        <i class="bi bi-arrow-left"></i> Kembali
                    </a>
                </div>
            </div>

            <!-- Info Card -->
            <div class="alert alert-info">
                <p class="small mb-0">
                    <strong>💡 Tip:</strong> Pantau email Anda untuk update status pemesanan dari admin.
                </p>
            </div>
        </div>
    </div>
@endsection
