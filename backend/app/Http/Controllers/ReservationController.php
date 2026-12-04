<?php

namespace App\Http\Controllers;

use App\Models\Reservation;
use App\Models\Vehicle;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ReservationController extends Controller
{
    public function index(Request $request)
    {
        $query = Reservation::with(['user', 'vehicle']);

        if ($request->user()->role !== 'admin') {
            $query->where('user_id', $request->user()->id);
        }

        return response()->json($query->latest()->get());
    }

    public function store(Request $request)
    {
        $isAdmin = $request->user()->role === 'admin';
        $data = $request->validate([
            'user_id' => [
                $isAdmin ? 'required' : 'prohibited',
                'integer',
                Rule::exists('users', 'id')->where('role', 'client'),
            ],
            'vehicle_id' => 'required|exists:vehicles,id',
            'date_debut' => $isAdmin
                ? 'required|date'
                : 'required|date|after_or_equal:today',
            'date_fin' => 'required|date|after_or_equal:date_debut',
            'commentaire' => 'nullable|string',
        ]);

        return $this->createReservation($request, $data);
    }

    public function show(Request $request, Reservation $reservation)
    {
        abort_unless(
            $request->user()->role === 'admin'
                || $reservation->user_id === $request->user()->id,
            403
        );

        return response()->json($reservation->load(['user', 'vehicle']));
    }

    public function update(Request $request, Reservation $reservation)
    {
        $isAdmin = $request->user()->role === 'admin';

        if (!$isAdmin && $reservation->user_id !== $request->user()->id) {
            abort(403);
        }

        if (!$isAdmin && $reservation->statut !== 'en_attente') {
            return response()->json([
                'message' => 'Seules les réservations en attente peuvent être modifiées.',
            ], 422);
        }

        $data = $request->validate([
            'user_id' => [
                $isAdmin ? 'required' : 'prohibited',
                'integer',
                Rule::exists('users', 'id')->where('role', 'client'),
            ],
            'vehicle_id' => 'required|exists:vehicles,id',
            'date_debut' => 'required|date',
            'date_fin' => 'required|date|after_or_equal:date_debut',
            'commentaire' => 'nullable|string',
        ]);

        $userId = $isAdmin ? $data['user_id'] : $request->user()->id;
        $vehicle = Vehicle::findOrFail($data['vehicle_id']);

        if (
            $vehicle->statut !== 'disponible'
            && (int) $vehicle->id !== (int) $reservation->vehicle_id
        ) {
            return response()->json([
                'message' => 'Ce véhicule est indisponible.',
            ], 422);
        }

        if ($this->hasDateConflict($vehicle, $data, $reservation->id)) {
            return response()->json([
                'message' => 'Véhicule déjà réservé pour cette période.',
            ], 422);
        }

        $reservation->update([
            'user_id' => $userId,
            'vehicle_id' => $vehicle->id,
            'date_debut' => $data['date_debut'],
            'date_fin' => $data['date_fin'],
            'nombre_jours' => $this->nombreJours($data),
            'prix_total' => $this->nombreJours($data) * $vehicle->prix_journalier,
            'commentaire' => $data['commentaire'] ?? null,
        ]);

        return response()->json([
            'message' => 'Réservation modifiée avec succès.',
            'reservation' => $reservation->fresh()->load(['user', 'vehicle']),
        ]);
    }

    public function destroy(Request $request, Reservation $reservation)
    {
        $isAdmin = $request->user()->role === 'admin';

        if (!$isAdmin && $reservation->user_id !== $request->user()->id) {
            abort(403);
        }

        if (!$isAdmin && $reservation->statut !== 'en_attente') {
            return response()->json([
                'message' => 'Seules les réservations en attente peuvent être supprimées.',
            ], 422);
        }

        $reservation->delete();

        return response()->noContent();
    }

    public function updateStatus(Request $request, Reservation $reservation)
    {
        abort_unless($request->user()->role === 'admin', 403);

        $data = $request->validate([
            'statut' => 'required|in:confirmee,refusee,annulee,terminee',
        ]);

        $transitions = [
            'en_attente' => ['confirmee', 'refusee', 'annulee'],
            'confirmee' => ['annulee', 'terminee'],
        ];

        if (!in_array($data['statut'], $transitions[$reservation->statut] ?? [], true)) {
            return response()->json([
                'message' => 'Changement de statut non autorisé.',
            ], 422);
        }

        $reservation->update(['statut' => $data['statut']]);

        return response()->json([
            'message' => 'Statut modifié avec succès.',
            'reservation' => $reservation->fresh(),
        ]);
    }

    private function createReservation(Request $request, array $data)
    {
        $vehicle = Vehicle::findOrFail($data['vehicle_id']);

        if ($vehicle->statut !== 'disponible') {
            return response()->json([
                'message' => 'Ce véhicule est indisponible.',
            ], 422);
        }

        if ($this->hasDateConflict($vehicle, $data)) {
            return response()->json([
                'message' => 'Véhicule déjà réservé pour cette période.',
            ], 422);
        }

        $nombreJours = $this->nombreJours($data);
        $reservation = Reservation::create([
            'user_id' => $request->user()->role === 'admin'
                ? $data['user_id']
                : $request->user()->id,
            'vehicle_id' => $vehicle->id,
            'date_debut' => $data['date_debut'],
            'date_fin' => $data['date_fin'],
            'nombre_jours' => $nombreJours,
            'prix_total' => $nombreJours * $vehicle->prix_journalier,
            'statut' => 'en_attente',
            'commentaire' => $data['commentaire'] ?? null,
        ]);

        return response()->json([
            'message' => 'Réservation effectuée avec succès.',
            'reservation' => $reservation->load(['user', 'vehicle']),
        ], 201);
    }

    private function hasDateConflict(
        Vehicle $vehicle,
        array $data,
        ?int $reservationId = null
    ): bool {
        return Reservation::where('vehicle_id', $vehicle->id)
            ->whereIn('statut', ['en_attente', 'confirmee'])
            ->whereDate('date_debut', '<=', $data['date_fin'])
            ->whereDate('date_fin', '>=', $data['date_debut'])
            ->when($reservationId, fn ($query) => $query->where('id', '!=', $reservationId))
            ->exists();
    }

    private function nombreJours(array $data): int
    {
        return (int) Carbon::parse($data['date_debut'])
            ->startOfDay()
            ->diffInDays(Carbon::parse($data['date_fin'])->startOfDay()) + 1;
    }
}
