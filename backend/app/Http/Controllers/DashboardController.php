<?php

namespace App\Http\Controllers;

use App\Models\Vehicle;
use App\Models\Reservation;
use App\Models\User;

class DashboardController extends Controller
{
    public function index()
    {
        return response()->json([
            'total_vehicules' => Vehicle::count(),
            'vehicules_disponibles' => Vehicle::where('statut', 'disponible')->count(),
            'total_reservations' => Reservation::count(),
            'total_clients' => User::where('role', 'client')->count(),
            'reservations_en_attente' => Reservation::where('statut', 'en_attente')->count(),
            'reservations_confirmees' => Reservation::where('statut', 'confirmee')->count(),
            'reservations_refusees' => Reservation::where('statut', 'refusee')->count(),
            'reservations_annulees' => Reservation::where('statut', 'annulee')->count(),
            'reservations_terminees' => Reservation::where('statut', 'terminee')->count(),
            'reservations_recentes' => Reservation::with(['user', 'vehicle'])
                ->latest()
                ->take(5)
                ->get(),
        ]);
    }
}