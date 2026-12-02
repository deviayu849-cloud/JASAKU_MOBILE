<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        $users = [
            [
                'name' => 'Admin Super',
                'email' => 'admin@jasaku.com',
                'password' => 'Admin@123456',
                'role' => 'admin',
            ],
            [
                'name' => 'Admin Secondary',
                'email' => 'admin2@jasaku.com',
                'password' => 'SecurePass123!',
                'role' => 'admin',
            ],
            [
                'name' => 'Customer One',
                'email' => 'customer1@example.com',
                'password' => 'Customer@123',
                'role' => 'customer',
            ],
            [
                'name' => 'Budi Customer',
                'email' => 'budi@example.com',
                'password' => 'Budi@12345',
                'role' => 'customer',
            ],
            [
                'name' => 'Siti Customer',
                'email' => 'siti@example.com',
                'password' => 'Siti@12345',
                'role' => 'customer',
            ],
            [
                'name' => 'Test Customer',
                'email' => 'test.customer@example.com',
                'password' => 'TestPass@123',
                'role' => 'customer',
            ],
            [
                'name' => 'Ahmad Teknisi',
                'email' => 'ahmad.teknisi@provider.com',
                'password' => 'TechPass@123',
                'role' => 'technician',
            ],
            [
                'name' => 'Budi Service',
                'email' => 'budi.service@provider.com',
                'password' => 'Service@123',
                'role' => 'technician',
            ],
            [
                'name' => 'Doni Maintenance',
                'email' => 'doni.maintenance@provider.com',
                'password' => 'Maintain@123',
                'role' => 'technician',
            ],
            [
                'name' => 'Roni Junior',
                'email' => 'roni.junior@provider.com',
                'password' => 'Junior@123',
                'role' => 'technician',
            ],
            [
                'name' => 'Hendra Professional',
                'email' => 'hendra.pro@provider.com',
                'password' => 'ProTech@123',
                'role' => 'technician',
            ],
        ];

        foreach ($users as $data) {
            User::firstOrCreate(
                ['email' => $data['email']],
                [
                    'name' => $data['name'],
                    'password' => Hash::make($data['password']),
                    'role' => $data['role'],
                    'email_verified_at' => now(),
                ]
            );
        }
    }
}
