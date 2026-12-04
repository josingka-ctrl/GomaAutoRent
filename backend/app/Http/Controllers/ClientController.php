<?php

namespace App\Http\Controllers;

use App\Models\Reservation;
use App\Models\User;
use App\Support\PublicImageStorage;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

class ClientController extends Controller
{
    public function index()
    {
        $clients = User::where('role', 'client')
            ->withCount([
                'reservations as total_reservations',
                'reservations as reservations_en_attente' => fn ($query) => $query->where('statut', 'en_attente'),
                'reservations as reservations_confirmees' => fn ($query) => $query->where('statut', 'confirmee'),
                'reservations as reservations_terminees' => fn ($query) => $query->where('statut', 'terminee'),
            ])
            ->withSum([
                'reservations as montant_total' => fn ($query) => $query->where('statut', 'terminee'),
            ], 'prix_total')
            ->latest()
            ->get(['id', 'name', 'email', 'photo', 'created_at']);

        return response()->json($clients);
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|max:255|unique:users,email',
            'password' => 'required|string|min:8',
            'photo' => 'nullable|string|max:2048',
            'photo_file' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        if ($request->hasFile('photo_file')) {
            $data['photo'] = PublicImageStorage::store(
                $request->file('photo_file'),
                'clients'
            );
        }

        unset($data['photo_file']);
        $data['password'] = Hash::make($data['password']);
        $data['role'] = 'client';

        $client = User::create($data);

        return response()->json($client, 201);
    }

    public function show(User $client)
    {
        abort_unless($client->role === 'client', 404);

        $reservations = Reservation::with('vehicle')
            ->where('user_id', $client->id)
            ->latest()
            ->get();

        return response()->json([
            'client' => $client,
            'total_reservations' => $reservations->count(),
            'montant_total' => $reservations
                ->where('statut', 'terminee')
                ->sum('prix_total'),
            'reservations' => $reservations,
        ]);
    }

    public function update(Request $request, User $client)
    {
        abort_unless($client->role === 'client', 404);

        $data = $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'email' => [
                'sometimes',
                'required',
                'email',
                'max:255',
                Rule::unique('users', 'email')->ignore($client->id),
            ],
            'password' => 'nullable|string|min:8',
            'photo' => 'sometimes|nullable|string|max:2048',
            'photo_file' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        $anciennePhoto = $client->photo;

        if ($request->hasFile('photo_file')) {
            $data['photo'] = PublicImageStorage::store(
                $request->file('photo_file'),
                'clients'
            );
        }

        unset($data['photo_file']);

        if (empty($data['password'])) {
            unset($data['password']);
        } else {
            $data['password'] = Hash::make($data['password']);
        }

        $client->update($data);

        if ($anciennePhoto !== $client->photo) {
            PublicImageStorage::delete($anciennePhoto);
        }

        return response()->json($client->fresh());
    }

    public function destroy(User $client)
    {
        abort_unless($client->role === 'client', 404);

        if ($client->reservations()->exists()) {
            return response()->json([
                'message' => 'Ce client possède des réservations et ne peut pas être supprimé.',
            ], 409);
        }

        $photo = $client->photo;
        $client->delete();
        PublicImageStorage::delete($photo);

        return response()->noContent();
    }
}
