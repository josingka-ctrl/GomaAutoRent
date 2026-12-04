<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Vehicle extends Model
{
    protected $fillable = [
        'marque',
        'modele',
        'immatriculation',
        'annee',
        'couleur',
        'categorie',
        'carburant',
        'nombre_places',
        'kilometrage',
        'prix_journalier',
        'photo',
        'statut',
        'description',
    ];

    protected $casts = [
        'annee' => 'integer',
        'nombre_places' => 'integer',
        'kilometrage' => 'integer',
        'prix_journalier' => 'decimal:2',
    ];

    public function reservations()
    {
        return $this->hasMany(Reservation::class);
    }
}