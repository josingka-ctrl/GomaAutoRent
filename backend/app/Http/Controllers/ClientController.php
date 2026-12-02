<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Models\Reservation;
use Illuminate\Http\Request;

class ClientController extends Controller
{
    // LISTE DES CLIENTS

    public function index(Request $request)
    {
        if ($request->user()->role !== 'admin') {
            return response()->json([
                'message' => 'Accès non autorisé'
            ], 403);
        }

        $clients = User::where('role', 'client')
            ->select('id', 'name', 'email', 'created_at')
            ->latest()
            ->get();

        $clients = $clients->map(function ($client) {

            $reservations = Reservation::where(
                'user_id',
                $client->id
            );

            return [
                'id' => $client->id,
                'name' => $client->name,
                'email' => $client->email,
                'created_at' => $client->created_at,

                'total_reservations' =>
                    (clone $reservations)->count(),

                'reservations_en_attente' =>
                    (clone $reservations)
                    ->where('statut', 'en_attente')
                    ->count(),

                'reservations_confirmees' =>
                    (clone $reservations)
                    ->where('statut', 'confirmee')
                    ->count(),

                'reservations_terminees' =>
                    (clone $reservations)
                    ->where('statut', 'terminee')
                    ->count(),

                'montant_total' =>
                    (clone $reservations)
                    ->where('statut', 'terminee')
                    ->sum('prix_total'),
            ];
        });

        return response()->json($clients);
    }

    // DETAILS D'UN CLIENT

    public function show(Request $request, $id)
    {
        if ($request->user()->role !== 'admin') {
            return response()->json([
                'message' => 'Accès non autorisé'
            ], 403);
        }

        $client = User::where('role', 'client')
            ->select('id', 'name', 'email', 'created_at')
            ->findOrFail($id);

        $reservations = Reservation::with('vehicle')
            ->where('user_id', $client->id)
            ->latest()
            ->get();

        return response()->json([
            'client' => $client,

            'total_reservations' =>
                $reservations->count(),

            'montant_total' =>
                $reservations
                ->where('statut', 'terminee')
                ->sum('prix_total'),

            'reservations' => $reservations,
        ]);
    }
}
