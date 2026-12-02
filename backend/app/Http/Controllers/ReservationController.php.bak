<?php

namespace App\Http\Controllers;

use App\Models\Reservation;
use App\Models\Vehicle;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Carbon\Carbon;

class ReservationController extends Controller
{
    // ==========================================
    // LISTE DES RESERVATIONS
    // ==========================================

    public function index(Request $request)
    {
        $query = Reservation::with(['user', 'vehicle']);

        if ($request->user()->role !== 'admin') {
            $query->where(
                'user_id',
                $request->user()->id
            );
        }

        return response()->json(
            $query->latest()->get()
        );
    }

    // ==========================================
    // CREATION D'UNE RESERVATION
    // ==========================================

    public function store(Request $request)
    {
        $data = $request->validate([
            'vehicle_id' => 'required|exists:vehicles,id',
            'date_debut' => 'required|date|after_or_equal:today',
            'date_fin' => 'required|date|after_or_equal:date_debut',
            'commentaire' => 'nullable|string',
        ]);

        // DIAGNOSTIC TEMPORAIRE

        Log::info('TEST RESERVATION', [
            'user_id' => $request->user()->id,
            'vehicle_id' => $data['vehicle_id'],
            'date_debut' => $data['date_debut'],
            'date_fin' => $data['date_fin'],
        ]);

        // RECHERCHE DU VEHICULE

        $vehicle = Vehicle::findOrFail(
            $data['vehicle_id']
        );

        // VERIFICATION DU STATUT

        if ($vehicle->statut !== 'disponible') {
            return response()->json([
                'message' => 'Ce véhicule est indisponible'
            ], 422);
        }

        // VERIFICATION DES CONFLITS DE DATES

        $conflits = Reservation::where(
                'vehicle_id',
                $vehicle->id
            )
            ->whereIn('statut', [
                'en_attente',
                'confirmee'
            ])
            ->whereDate(
                'date_debut',
                '<=',
                $data['date_fin']
            )
            ->whereDate(
                'date_fin',
                '>=',
                $data['date_debut']
            )
            ->get([
                'id',
                'vehicle_id',
                'date_debut',
                'date_fin',
                'statut'
            ]);

        // ENREGISTREMENT DU RESULTAT DU DIAGNOSTIC

        Log::info('VERIFICATION DISPONIBILITE', [
            'vehicle_id' => $vehicle->id,
            'date_debut' => $data['date_debut'],
            'date_fin' => $data['date_fin'],
            'nombre_conflits' => $conflits->count(),
            'conflits' => $conflits->toArray(),
        ]);

        // REFUS EN CAS DE CONFLIT

        if ($conflits->isNotEmpty()) {
            return response()->json([
                'message' =>
                    'Véhicule déjà réservé pour cette période'
            ], 422);
        }

        // CALCUL DU NOMBRE DE JOURS

        $debut = Carbon::parse(
            $data['date_debut']
        );

        $fin = Carbon::parse(
            $data['date_fin']
        );

        $nombreJours =
            (int) $debut->diffInDays($fin) + 1;

        // CALCUL DU PRIX TOTAL

        $prixTotal =
            $nombreJours * $vehicle->prix_journalier;

        // ENREGISTREMENT DE LA RESERVATION

        $reservation = Reservation::create([
            'user_id' => $request->user()->id,
            'vehicle_id' => $vehicle->id,
            'date_debut' => $data['date_debut'],
            'date_fin' => $data['date_fin'],
            'nombre_jours' => $nombreJours,
            'prix_total' => $prixTotal,
            'statut' => 'en_attente',
            'commentaire' =>
                $data['commentaire'] ?? null,
        ]);

        Log::info('RESERVATION REUSSIE', [
            'reservation_id' => $reservation->id,
            'vehicle_id' => $vehicle->id,
            'nombre_jours' => $nombreJours,
            'prix_total' => $prixTotal,
        ]);

        return response()->json([
            'message' =>
                'Réservation effectuée avec succès',
            'reservation' => $reservation
        ], 201);
    }

    // ==========================================
    // MODIFICATION DU STATUT
    // ==========================================

    public function updateStatus(
        Request $request,
        Reservation $reservation
    ) {
        // VERIFICATION DES AUTORISATIONS

        if ($request->user()->role !== 'admin') {
            return response()->json([
                'message' => 'Accès non autorisé'
            ], 403);
        }

        // VALIDATION DU NOUVEAU STATUT

        $data = $request->validate([
            'statut' =>
                'required|in:confirmee,refusee,annulee,terminee',
        ]);

        // TRANSITIONS AUTORISEES

        $transitions = [
            'en_attente' => [
                'confirmee',
                'refusee',
                'annulee'
            ],

            'confirmee' => [
                'annulee',
                'terminee'
            ],
        ];

        if (!in_array(
            $data['statut'],
            $transitions[$reservation->statut] ?? []
        )) {
            return response()->json([
                'message' =>
                    'Changement de statut non autorisé'
            ], 422);
        }

        // ENREGISTREMENT DU NOUVEAU STATUT

        $reservation->statut = $data['statut'];

        $reservation->save();

        return response()->json([
            'message' =>
                'Statut modifié avec succès',
            'reservation' => $reservation
        ]);
    }
}