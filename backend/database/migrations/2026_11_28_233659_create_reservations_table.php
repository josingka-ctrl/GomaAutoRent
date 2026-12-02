<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reservations', function (Blueprint $table) {
            $table->id();

            $table->foreignId('user_id')
                ->constrained('users')
                ->restrictOnDelete();

            $table->foreignId('vehicle_id')
                ->constrained('vehicles')
                ->restrictOnDelete();

            $table->date('date_debut');
            $table->date('date_fin');
            $table->integer('nombre_jours');
            $table->decimal('prix_total', 12, 2);

            $table->enum('statut', [
                'en_attente',
                'confirmee',
                'refusee',
                'annulee',
                'terminee'
            ])->default('en_attente');

            $table->text('commentaire')->nullable();

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reservations');
    }
};