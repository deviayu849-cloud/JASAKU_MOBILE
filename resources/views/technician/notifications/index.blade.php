@extends('layouts.app')

@section('title', 'Notifikasi Teknisi')

@section('content')
<div class="container py-3">
    <!-- Page Title & Header Actions -->
    <div class="d-flex flex-column flex-md-row align-items-md-center justify-content-between mb-4 gap-2">
        <div class="page-title mb-0">
            <h1 class="h3 d-flex align-items-center gap-2 mb-1">
                <i class="bi bi-bell-fill text-primary"></i>
                Notifikasi Teknisi
            </h1>
            <p class="text-muted mb-0 small">Pantau pembaruan pesanan servis, pembayaran, rating, dan penugasan terbaru.</p>
        </div>
        <div class="d-flex align-items-center gap-2 flex-wrap">
            @if($unreadCount > 0)
                <form action="{{ route('technician.notifications.markAllRead') }}" method="POST" class="d-inline">
                    @csrf
                    @method('PUT')
                    <button type="submit" class="btn btn-sm btn-outline-primary d-flex align-items-center gap-1">
                        <i class="bi bi-check2-all"></i>
                        <span>Tandai Semua Dibaca</span>
                    </button>
                </form>
            @endif

            @if($readCount > 0)
                <form action="{{ route('technician.notifications.clearRead') }}" method="POST" class="d-inline"
                      onsubmit="return confirm('Apakah Anda yakin ingin menghapus semua notifikasi yang sudah dibaca?');">
                    @csrf
                    @method('DELETE')
                    <button type="submit" class="btn btn-sm btn-outline-secondary d-flex align-items-center gap-1">
                        <i class="bi bi-trash"></i>
                        <span>Bersihkan yang Dibaca</span>
                    </button>
                </form>
            @endif

            <a href="{{ route('technician.dashboard') }}" class="btn btn-sm btn-light border d-flex align-items-center gap-1">
                <i class="bi bi-speedometer2"></i>
                <span>Dashboard</span>
            </a>
        </div>
    </div>

    <!-- Alert Success -->
    @if(session('success'))
        <div class="alert alert-success alert-dismissible fade show d-flex align-items-center gap-2 mb-4" role="alert">
            <i class="bi bi-check-circle-fill"></i>
            <div>{{ session('success') }}</div>
            <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
        </div>
    @endif

    <!-- Alert Error -->
    @if(session('error'))
        <div class="alert alert-danger alert-dismissible fade show d-flex align-items-center gap-2 mb-4" role="alert">
            <i class="bi bi-exclamation-triangle-fill"></i>
            <div>{{ session('error') }}</div>
            <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
        </div>
    @endif

    <!-- Quick Stats Cards -->
    <div class="row g-3 mb-4">
        <div class="col-6 col-md-4">
            <a href="{{ route('technician.notifications.index', ['filter' => 'all', 'type' => request('type', 'all')]) }}"
               class="text-decoration-none">
                <div class="card border-0 shadow-sm h-100 {{ $filter === 'all' ? 'border-primary border-2 shadow' : '' }}"
                     style="border-top: 4px solid #0066cc !important;">
                    <div class="card-body py-3">
                        <div class="d-flex align-items-center justify-content-between">
                            <div>
                                <div class="text-muted small">Total Notifikasi</div>
                                <h3 class="mb-0 fw-bold text-dark">{{ $totalCount }}</h3>
                            </div>
                            <div class="fs-1 text-primary opacity-25">
                                <i class="bi bi-bell"></i>
                            </div>
                        </div>
                    </div>
                </div>
            </a>
        </div>

        <div class="col-6 col-md-4">
            <a href="{{ route('technician.notifications.index', ['filter' => 'unread', 'type' => request('type', 'all')]) }}"
               class="text-decoration-none">
                <div class="card border-0 shadow-sm h-100 {{ $filter === 'unread' ? 'border-danger border-2 shadow' : '' }}"
                     style="border-top: 4px solid #dc3545 !important;">
                    <div class="card-body py-3">
                        <div class="d-flex align-items-center justify-content-between">
                            <div>
                                <div class="text-muted small">Belum Dibaca</div>
                                <h3 class="mb-0 fw-bold text-danger">{{ $unreadCount }}</h3>
                            </div>
                            <div class="fs-1 text-danger opacity-25">
                                <i class="bi bi-envelope-exclamation"></i>
                            </div>
                        </div>
                    </div>
                </div>
            </a>
        </div>

        <div class="col-12 col-md-4">
            <a href="{{ route('technician.notifications.index', ['filter' => 'read', 'type' => request('type', 'all')]) }}"
               class="text-decoration-none">
                <div class="card border-0 shadow-sm h-100 {{ $filter === 'read' ? 'border-success border-2 shadow' : '' }}"
                     style="border-top: 4px solid #198754 !important;">
                    <div class="card-body py-3">
                        <div class="d-flex align-items-center justify-content-between">
                            <div>
                                <div class="text-muted small">Sudah Dibaca</div>
                                <h3 class="mb-0 fw-bold text-success">{{ $readCount }}</h3>
                            </div>
                            <div class="fs-1 text-success opacity-25">
                                <i class="bi bi-envelope-check"></i>
                            </div>
                        </div>
                    </div>
                </div>
            </a>
        </div>
    </div>

    <!-- Filter & Categories Tabs -->
    <div class="card border-0 shadow-sm mb-4">
        <div class="card-body p-3">
            <div class="d-flex flex-wrap align-items-center justify-content-between gap-2">
                <!-- Status Filter Pills -->
                <ul class="nav nav-pills gap-1">
                    <li class="nav-item">
                        <a class="nav-link py-1 px-3 {{ $filter === 'all' ? 'active' : '' }}"
                           href="{{ route('technician.notifications.index', ['filter' => 'all', 'type' => request('type', 'all')]) }}">
                            Semua <span class="badge {{ $filter === 'all' ? 'bg-light text-dark' : 'bg-secondary' }} ms-1">{{ $totalCount }}</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link py-1 px-3 {{ $filter === 'unread' ? 'active bg-danger' : '' }}"
                           href="{{ route('technician.notifications.index', ['filter' => 'unread', 'type' => request('type', 'all')]) }}">
                            Belum Dibaca <span class="badge {{ $filter === 'unread' ? 'bg-light text-danger' : 'bg-danger' }} ms-1">{{ $unreadCount }}</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link py-1 px-3 {{ $filter === 'read' ? 'active bg-success' : '' }}"
                           href="{{ route('technician.notifications.index', ['filter' => 'read', 'type' => request('type', 'all')]) }}">
                            Sudah Dibaca <span class="badge {{ $filter === 'read' ? 'bg-light text-success' : 'bg-secondary' }} ms-1">{{ $readCount }}</span>
                        </a>
                    </li>
                </ul>

                <!-- Type Filter Chips -->
                <div class="d-flex align-items-center gap-1 flex-wrap">
                    <span class="text-muted small me-1">Kategori:</span>
                    <a href="{{ route('technician.notifications.index', ['filter' => $filter, 'type' => 'all']) }}"
                       class="btn btn-sm {{ request('type', 'all') === 'all' ? 'btn-dark' : 'btn-light border' }} py-0 px-2" style="font-size: 12px;">
                        Semua
                    </a>
                    <a href="{{ route('technician.notifications.index', ['filter' => $filter, 'type' => 'booking']) }}"
                       class="btn btn-sm {{ request('type') === 'booking' ? 'btn-primary' : 'btn-light border' }} py-0 px-2" style="font-size: 12px;">
                        <i class="bi bi-tools me-1"></i>Pesanan ({{ $typeCounts['booking'] ?? 0 }})
                    </a>
                    <a href="{{ route('technician.notifications.index', ['filter' => $filter, 'type' => 'payment']) }}"
                       class="btn btn-sm {{ request('type') === 'payment' ? 'btn-success' : 'btn-light border' }} py-0 px-2" style="font-size: 12px;">
                        <i class="bi bi-credit-card me-1"></i>Pembayaran ({{ $typeCounts['payment'] ?? 0 }})
                    </a>
                    <a href="{{ route('technician.notifications.index', ['filter' => $filter, 'type' => 'rating']) }}"
                       class="btn btn-sm {{ request('type') === 'rating' ? 'btn-warning text-dark' : 'btn-light border' }} py-0 px-2" style="font-size: 12px;">
                        <i class="bi bi-star me-1"></i>Rating ({{ $typeCounts['rating'] ?? 0 }})
                    </a>
                    <a href="{{ route('technician.notifications.index', ['filter' => $filter, 'type' => 'cancellation']) }}"
                       class="btn btn-sm {{ request('type') === 'cancellation' ? 'btn-danger' : 'btn-light border' }} py-0 px-2" style="font-size: 12px;">
                        <i class="bi bi-x-circle me-1"></i>Batal ({{ $typeCounts['cancellation'] ?? 0 }})
                    </a>
                </div>
            </div>
        </div>
    </div>

    <!-- Notification List -->
    @forelse($notifications as $notification)
        @php
            $type = strtolower($notification->type ?? 'system');
            if (in_array($type, ['booking', 'order'])) {
                $iconClass = 'bi-tools';
                $iconBg = '#e6f0fa';
                $iconColor = '#0066cc';
                $badgeBg = 'bg-primary';
                $badgeLabel = 'Pesanan';
                $actionUrl = route('technician.bookings.index');
                $actionLabel = 'Lihat Pesanan';
            } elseif ($type === 'payment') {
                $iconClass = 'bi-wallet2';
                $iconBg = '#e8f7ee';
                $iconColor = '#198754';
                $badgeBg = 'bg-success';
                $badgeLabel = 'Pembayaran';
                $actionUrl = route('technician.earnings.index');
                $actionLabel = 'Lihat Pendapatan';
            } elseif ($type === 'rating') {
                $iconClass = 'bi-star-fill';
                $iconBg = '#fff8e6';
                $iconColor = '#ffc107';
                $badgeBg = 'bg-warning text-dark';
                $badgeLabel = 'Rating';
                $actionUrl = route('technician.ratings.index');
                $actionLabel = 'Lihat Ulasan';
            } elseif (in_array($type, ['cancellation', 'cancelled', 'cancel'])) {
                $iconClass = 'bi-x-octagon-fill';
                $iconBg = '#fde8e8';
                $iconColor = '#dc3545';
                $badgeBg = 'bg-danger';
                $badgeLabel = 'Pembatalan';
                $actionUrl = route('technician.bookings.index');
                $actionLabel = 'Lihat Pesanan';
            } elseif (in_array($type, ['reschedule', 'rescheduled'])) {
                $iconClass = 'bi-calendar-event';
                $iconBg = '#f3e8ff';
                $iconColor = '#6f42c1';
                $badgeBg = 'bg-secondary text-white';
                $badgeLabel = 'Jadwal Diubah';
                $actionUrl = route('technician.bookings.index');
                $actionLabel = 'Lihat Jadwal';
            } elseif (in_array($type, ['reminder', 'schedule_reminder'])) {
                $iconClass = 'bi-alarm-fill';
                $iconBg = '#ffedd5';
                $iconColor = '#c2410c';
                $badgeBg = 'bg-warning text-dark';
                $badgeLabel = 'Pengingat';
                $actionUrl = route('technician.bookings.index');
                $actionLabel = 'Lihat Tugas';
            } else {
                $iconClass = 'bi-bell-fill';
                $iconBg = '#f0f3f6';
                $iconColor = '#6c757d';
                $badgeBg = 'bg-secondary';
                $badgeLabel = 'Info';
                $actionUrl = null;
                $actionLabel = null;
            }
        @endphp

        <div class="card mb-3 border-0 shadow-sm {{ $notification->is_read ? 'opacity-75' : 'border-start border-4 border-primary' }}"
             style="transition: all 0.2s ease;">
            <div class="card-body p-3 p-md-4">
                <div class="d-flex align-items-start gap-3">
                    <!-- Icon Type -->
                    <div class="d-flex align-items-center justify-content-center rounded-3 flex-shrink-0"
                         style="width: 48px; height: 48px; background-color: {{ $iconBg }}; color: {{ $iconColor }};">
                        <i class="bi {{ $iconClass }} fs-4"></i>
                    </div>

                    <!-- Main Content -->
                    <div class="flex-grow-1 min-w-0">
                        <div class="d-flex flex-wrap align-items-center justify-content-between gap-1 mb-1">
                            <div class="d-flex align-items-center gap-2 flex-wrap">
                                <h6 class="mb-0 fw-bold {{ $notification->is_read ? 'text-secondary' : 'text-dark' }}">
                                    {{ $notification->title }}
                                </h6>
                                <span class="badge {{ $badgeBg }}" style="font-size: 10px;">{{ $badgeLabel }}</span>
                                @if(!$notification->is_read)
                                    <span class="badge bg-danger rounded-pill" style="font-size: 10px;">Baru</span>
                                @endif
                            </div>
                            <small class="text-muted d-flex align-items-center gap-1" title="{{ $notification->created_at->format('d/m/Y H:i') }}">
                                <i class="bi bi-clock"></i>
                                {{ $notification->created_at->diffForHumans() }}
                            </small>
                        </div>

                        <p class="mb-2 text-secondary {{ $notification->is_read ? 'small' : '' }}">
                            {{ $notification->message }}
                        </p>

                        <!-- Actions Row -->
                        <div class="d-flex align-items-center justify-content-between flex-wrap gap-2 pt-2 border-top">
                            <div class="d-flex align-items-center gap-2">
                                @if($actionUrl)
                                    <a href="{{ $actionUrl }}" class="btn btn-sm btn-outline-primary py-1 px-2" style="font-size: 12px;">
                                        <i class="bi bi-arrow-right-circle me-1"></i>{{ $actionLabel }}
                                    </a>
                                @endif
                            </div>

                            <div class="d-flex align-items-center gap-2">
                                @if(!$notification->is_read)
                                    <form method="POST" action="{{ route('technician.notifications.read', $notification->id) }}" class="d-inline">
                                        @csrf
                                        @method('PUT')
                                        <button type="submit" class="btn btn-sm btn-success py-1 px-2 d-flex align-items-center gap-1" style="font-size: 12px;">
                                            <i class="bi bi-check2"></i>
                                            <span>Tandai Sudah Dibaca</span>
                                        </button>
                                    </form>
                                @endif

                                <form method="POST" action="{{ route('technician.notifications.destroy', $notification->id) }}" class="d-inline"
                                      onsubmit="return confirm('Hapus notifikasi ini?');">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit" class="btn btn-sm btn-outline-danger py-1 px-2" style="font-size: 12px;" title="Hapus notifikasi">
                                        <i class="bi bi-trash"></i>
                                    </button>
                                </form>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    @empty
        <div class="card border-0 shadow-sm text-center py-5">
            <div class="card-body">
                <div class="text-muted mb-3" style="font-size: 3.5rem;">
                    <i class="bi bi-bell-slash"></i>
                </div>
                <h5 class="fw-bold text-dark mb-1">Tidak Ada Notifikasi</h5>
                <p class="text-muted small mb-3">
                    @if($filter === 'unread')
                        Semua notifikasi sudah Anda baca. Luar biasa!
                    @elseif($filter === 'read')
                        Belum ada notifikasi yang ditandai sudah dibaca.
                    @else
                        Belum ada notifikasi baru untuk Anda saat ini.
                    @endif
                </p>
                @if($filter !== 'all' || request('type', 'all') !== 'all')
                    <a href="{{ route('technician.notifications.index') }}" class="btn btn-sm btn-outline-primary">
                        <i class="bi bi-arrow-clockwise me-1"></i>Lihat Semua Notifikasi
                    </a>
                @endif
            </div>
        </div>
    @endforelse

    <!-- Pagination -->
    @if($notifications->hasPages())
        <div class="d-flex justify-content-center mt-4">
            {{ $notifications->links('pagination::bootstrap-5') }}
        </div>
    @endif
</div>
@endsection

