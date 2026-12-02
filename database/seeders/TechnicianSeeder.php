<?php

namespace Database\Seeders;

use App\Models\Technician;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class TechnicianSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $technicians = [
            [
                'name' => 'Hendra Gunawan',
                'phone' => '081111111111',
                'email' => 'hendra@example.com',
                'address' => 'Jl. Veteran No. 111',
                'specialization' => 'AC Split',
                'status' => 'available',
            ],
            [
                'name' => 'Yanto Hermawan',
                'phone' => '082222222222',
                'email' => 'yanto@example.com',
                'address' => 'Jl. Diponegoro No. 222',
                'specialization' => 'AC Window & Central',
                'status' => 'available',
            ],
            [
                'name' => 'Bambang Sudirjo',
                'phone' => '083333333333',
                'email' => 'bambang@example.com',
                'address' => 'Jl. Kartini No. 333',
                'specialization' => 'AC Split & Maintenance',
                'status' => 'busy',
            ],
            [
                'name' => 'Sutrisno',
                'phone' => '084444444444',
                'email' => 'sutrisno@example.com',
                'address' => 'Jl. Gajah Mada No. 444',
                'specialization' => 'All Type AC',
                'status' => 'available',
            ],
            [
                'name' => 'Wardi Setiawan',
                'phone' => '085555555555',
                'email' => 'wardi@example.com',
                'address' => 'Jl. Hayam Wuruk No. 555',
                'specialization' => 'AC Maintenance',
                'status' => 'available',
            ],
        ];

        DB::transaction(function () use ($technicians) {
            foreach ($technicians as $data) {

                // Cari akun User berdasarkan email.
                $user = User::firstOrNew([
                    'email' => $data['email'],
                ]);

                // Buat akun hanya jika belum tersedia.
                if (!$user->exists) {
                    $user->name = $data['name'];
                    $user->password = Hash::make('password');
                    $user->role = 'technician';
                    $user->email_verified_at = now();
                    $user->save();
                }

                // Pastikan akun tersebut memang teknisi.
                if ($user->role !== 'technician') {
                    throw new \RuntimeException(
                        'Role User bukan technician: ' . $data['email']
                    );
                }

                // Cari profil teknisi berdasarkan email.
                $technician = Technician::firstOrNew([
                    'email' => $data['email'],
                ]);

                // Buat profil hanya jika belum tersedia.
                if (!$technician->exists) {
                    $technician->fill($data);
                }

                // Jangan menimpa hubungan dengan User lain.
                if (
                    $technician->user_id !== null &&
                    $technician->user_id != $user->id
                ) {
                    throw new \RuntimeException(
                        'Profil teknisi sudah terhubung ke User lain: '
                        . $data['email']
                    );
                }

                // Hubungkan profil dengan akun User.
                $technician->user_id = $user->id;
                $technician->save();
            }
        });
    }
}
