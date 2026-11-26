<?php

namespace Database\Seeders;

use App\Models\Notification;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Database\Seeder;

class NotificationSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $technicianUsers = User::where('role', 'technician')->get();
        $customerUsers = User::where('role', 'customer')->get();

        // 1. Seed notifikasi untuk semua teknisi
        foreach ($technicianUsers as $techUser) {
            $samples = [
                [
                    'user_id' => $techUser->id,
                    'title' => 'Booking Servis Baru #102',
                    'message' => 'Ada pesanan servis baru (Cuci AC & Tambah Freon) yang ditugaskan kepada Anda. Silakan periksa jadwal dan detail booking.',
                    'type' => 'booking',
                    'is_read' => false,
                    'created_at' => Carbon::now()->subMinutes(15),
                    'updated_at' => Carbon::now()->subMinutes(15),
                ],
                [
                    'user_id' => $techUser->id,
                    'title' => 'Pembayaran Dikonfirmasi',
                    'message' => 'Pembayaran customer untuk pesanan servis #98 sebesar Rp 150.000 telah disetujui admin.',
                    'type' => 'payment',
                    'is_read' => false,
                    'created_at' => Carbon::now()->subHours(2),
                    'updated_at' => Carbon::now()->subHours(2),
                ],
                [
                    'user_id' => $techUser->id,
                    'title' => 'Kamu Mendapatkan Rating Baru',
                    'message' => 'Pelanggan memberikan rating 5/5 bintang. Ulasan: Teknisi sangat profesional, pengerjaan cepat dan bersih!',
                    'type' => 'rating',
                    'is_read' => true,
                    'created_at' => Carbon::now()->subDay(),
                    'updated_at' => Carbon::now()->subDay(),
                ],
                [
                    'user_id' => $techUser->id,
                    'title' => 'Perubahan Jadwal Servis #102',
                    'message' => 'Pelanggan telah memajukan jadwal servis AC menjadi besok pukul 09:00 WIB. Harap sesuaikan agenda Anda.',
                    'type' => 'reschedule',
                    'is_read' => false,
                    'created_at' => Carbon::now()->subHours(1),
                    'updated_at' => Carbon::now()->subHours(1),
                ],
                [
                    'user_id' => $techUser->id,
                    'title' => 'Pengingat: Tugas Servis Hari Ini',
                    'message' => 'Anda memiliki 2 pekerjaan servis AC yang dijadwalkan hari ini. Pekerjaan pertama dimulai pukul 10:00 WIB di Jl. Melati No. 5.',
                    'type' => 'reminder',
                    'is_read' => false,
                    'created_at' => Carbon::now()->subMinutes(45),
                    'updated_at' => Carbon::now()->subMinutes(45),
                ],
                [
                    'user_id' => $techUser->id,
                    'title' => 'Pesanan Dibatalkan Customer',
                    'message' => 'Pelanggan telah membatalkan pesanan servis #87 karena jadwal bentrok.',
                    'type' => 'cancellation',
                    'is_read' => true,
                    'created_at' => Carbon::now()->subDays(3),
                    'updated_at' => Carbon::now()->subDays(3),
                ],
            ];

            foreach ($samples as $data) {
                Notification::create($data);
            }
        }

        // 2. Seed notifikasi untuk pelanggan (Customer)
        foreach ($customerUsers as $custUser) {
            $custSamples = [
                [
                    'user_id' => $custUser->id,
                    'title' => 'Booking Berhasil Dibuat',
                    'message' => 'Booking layanan servis AC Anda berhasil dibuat. Menunggu konfirmasi dari teknisi.',
                    'type' => 'booking',
                    'is_read' => false,
                    'created_at' => Carbon::now()->subMinutes(30),
                    'updated_at' => Carbon::now()->subMinutes(30),
                ],
                [
                    'user_id' => $custUser->id,
                    'title' => 'Pemesanan Diterima',
                    'message' => 'Kabar baik! Teknisi telah menerima pesanan servis kamu dan akan datang sesuai jadwal.',
                    'type' => 'booking',
                    'is_read' => false,
                    'created_at' => Carbon::now()->subHours(3),
                    'updated_at' => Carbon::now()->subHours(3),
                ],
                [
                    'user_id' => $custUser->id,
                    'title' => 'Jadwal Servis Berhasil Diubah',
                    'message' => 'Jadwal servis AC Anda berhasil diperbarui. Teknisi kami akan datang sesuai jadwal baru yang telah Anda tentukan.',
                    'type' => 'reschedule',
                    'is_read' => false,
                    'created_at' => Carbon::now()->subHours(1),
                    'updated_at' => Carbon::now()->subHours(1),
                ],
            ];

            foreach ($custSamples as $cData) {
                Notification::create($cData);
            }
        }

        $this->command?->info('NotificationSeeder: Berhasil menambahkan contoh notifikasi untuk teknisi dan pelanggan.');
    }
}

