<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('tax_remittances')) {
            return;
        }

        Schema::create('tax_remittances', function (Blueprint $table) {
            $table->id();
            $table->foreignId('payment_id')->unique()->constrained('payments')->onDelete('cascade');
            $table->foreignId('invoice_id')->constrained('invoices')->onDelete('cascade');
            $table->foreignId('booking_id')->constrained('bookings')->onDelete('cascade');
            $table->foreignId('technician_id')->constrained('technicians')->onDelete('cascade');
            $table->decimal('cash_received', 10, 2);
            $table->decimal('service_subtotal', 10, 2);
            $table->decimal('tax_amount', 10, 2);
            $table->string('destination_channel', 50)->default('DANA');
            $table->string('destination_account', 50)->default('0895325943083');
            $table->string('transfer_reference', 100)->nullable();
            $table->string('transfer_proof')->nullable();
            $table->text('notes')->nullable();
            $table->enum('status', ['unpaid', 'pending_verification', 'verified', 'rejected'])->default('unpaid');
            $table->timestamp('submitted_at')->nullable();
            $table->foreignId('verified_by')->nullable()->constrained('users')->onDelete('set null');
            $table->timestamp('verified_at')->nullable();
            $table->text('rejection_reason')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('tax_remittances');
    }
};
