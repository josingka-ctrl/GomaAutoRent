<?php

namespace App\Http\Controllers;

use App\Models\Reservation;
use App\Models\Vehicle;
use App\Models\User;
use Illuminate\Http\Request;
use Carbon\Carbon;
use App\Http\Controllers\StatistiqueController;

class StatistiqueController extends Controller
{
    public function index(Request $request)
    {
        // VERIFICATION DES AUTORISATIONS

        if ($request->user()?->role !== 'admin') {
            return response()->json([
                'message' => 'Accès non autorisé'
            ], 403);
        }

        // VALIDATION DES DATES

        $request->validate([
            'date_debut' => 'nullable|date',
            'date_fin' => 'nullable|date|after_or_equal:date_debut',
        ]);

        // REQUETE PRINCIPALE

        $query = Reservation::query();

        // FILTRAGE PAR PERIODE

        if ($request->filled('date_debut')) {
            $query->whereDate(
                'date_debut',
                '>=',
                $request->date_debut
            );
        }

        if ($request->filled('date_fin')) {
            $query->whereDate(
                'date_debut',
                '<=',
                $request->date_fin
            );
        }

        // TOTAL DES RESERVATIONS

        $totalReservations = (clone $query)->count();

        // RESERVATIONS PAR STATUT

        $enAttente = (clone $query)
            ->where('statut', 'en_attente')
            ->count();

        $confirmees = (clone $query)
            ->where('statut', 'confirmee')
            ->count();

        $refusees = (clone $query)
            ->where('statut', 'refusee')
            ->count();

        $annulees = (clone $query)
            ->where('statut', 'annulee')
            ->count();

        $terminees = (clone $query)
            ->where('statut', 'terminee')
            ->count();

        // MONTANT DES LOCATIONS TERMINEES

        $montantTotal = (clone $query)
            ->where('statut', 'terminee')
            ->sum('prix_total');

        // MONTANT DES LOCATIONS CONFIRMEES

        $montantConfirme = (clone $query)
            ->where('statut', 'confirmee')
            ->sum('prix_total');

        // STATISTIQUES DES VEHICULES

        $totalVehicules = Vehicle::count();

        $vehiculesDisponibles = Vehicle::where(
            'statut',
            'disponible'
        )->count();

        // STATISTIQUES DES CLIENTS

        $totalClients = User::where(
            'role',
            'client'
        )->count();

        $clientsActifs = (clone $query)
            ->distinct()
            ->count('user_id');

        // STATISTIQUES DES 12 DERNIERS MOIS

        $statistiquesMensuelles = [];

        $dateReference = $request->filled('date_fin')
            ? Carbon::parse($request->date_fin)
            : Carbon::now();

        for ($i = 11; $i >= 0; $i--) {

            $mois = $dateReference->copy()
                ->startOfMonth()
                ->subMonths($i);

            $debutMois = $mois->copy()->startOfMonth();

            $finMois = $mois->copy()->endOfMonth();

            $reservationsMois = (clone $query)
                ->whereBetween('date_debut', [
                    $debutMois,
                    $finMois
                ]);

            $nombre = (clone $reservationsMois)
                ->count();

            $nombreTerminees = (clone $reservationsMois)
                ->where('statut', 'terminee')
                ->count();

            $montant = (clone $reservationsMois)
                ->where('statut', 'terminee')
                ->sum('prix_total');

            $statistiquesMensuelles[] = [
                'mois' => $mois->format('m/Y'),

                'libelle' => $mois
                    ->locale('fr')
                    ->translatedFormat('M Y'),

                'reservations' => $nombre,

                'terminees' => $nombreTerminees,

                'montant' => round((float) $montant, 2),
            ];
        }

        // VEHICULES LES PLUS LOUES

        $meilleursVehicules = (clone $query)
            ->where('statut', 'terminee')
            ->select('vehicle_id')
            ->selectRaw(
                'COUNT(*) as total_reservations'
            )
            ->selectRaw(
                'SUM(prix_total) as montant_total'
            )
            ->with('vehicle:id,marque,modele')
            ->groupBy('vehicle_id')
            ->orderByDesc('total_reservations')
            ->orderByDesc('montant_total')
            ->limit(10)
            ->get();

        // CLASSEMENT DES CLIENTS

        $meilleursClients = (clone $query)
            ->where('statut', 'terminee')
            ->select('user_id')
            ->selectRaw(
                'COUNT(*) as total_reservations'
            )
            ->selectRaw(
                'SUM(prix_total) as montant_total'
            )
            ->with('user:id,name,email')
            ->groupBy('user_id')
            ->orderByDesc('montant_total')
            ->limit(10)
            ->get();

        // TAUX DE RESERVATIONS TERMINEES

        $tauxTerminees = $totalReservations > 0
            ? round(
                ($terminees / $totalReservations) * 100,
                2
            )
            : 0;

        // MONTANT MOYEN PAR LOCATION TERMINEE

        $montantMoyen = $terminees > 0
            ? round($montantTotal / $terminees, 2)
            : 0;

        // REPONSE JSON

        return response()->json([

            'periode' => [
                'date_debut' => $request->date_debut,
                'date_fin' => $request->date_fin,
            ],

            'total_vehicules' => $totalVehicules,

            'vehicules_disponibles' => $vehiculesDisponibles,

            'total_clients' => $totalClients,

            'clients_actifs' => $clientsActifs,

            'total_reservations' => $totalReservations,

            'reservations_en_attente' => $enAttente,

            'reservations_confirmees' => $confirmees,

            'reservations_refusees' => $refusees,

            'reservations_annulees' => $annulees,

            'reservations_terminees' => $terminees,

            'montant_total' => round(
                (float) $montantTotal,
                2
            ),

            'montant_confirme' => round(
                (float) $montantConfirme,
                2
            ),

            'montant_moyen' => $montantMoyen,

            'taux_terminees' => $tauxTerminees,

            'statistiques_mensuelles' => $statistiquesMensuelles,

            'meilleurs_vehicules' => $meilleursVehicules,

            'meilleurs_clients' => $meilleursClients,

        ]);
    }
}
