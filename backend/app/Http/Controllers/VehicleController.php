<?php

namespace App\Http\Controllers;

use App\Models\Vehicle;
use App\Support\PublicImageStorage;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class VehicleController extends Controller
{
    // Afficher tous les véhicules
    public function index()
    {
        return response()->json(Vehicle::all());
    }

    // Ajouter un véhicule
    public function store(Request $request)
    {
        $data = $request->validate($this->rules());

        if ($request->hasFile('photo_file')) {
            $data['photo'] = PublicImageStorage::store(
                $request->file('photo_file'),
                'vehicles'
            );
        }

        unset($data['photo_file']);
        $vehicle = Vehicle::create($data);

        return response()->json($vehicle, 201);
    }

    // Afficher un seul véhicule
    public function show(Vehicle $vehicle)
    {
        return response()->json($vehicle);
    }

    // Modifier un véhicule
    public function update(Request $request, Vehicle $vehicle)
    {
        $data = $request->validate(
            $this->rules($vehicle)
        );

        $anciennePhoto = $vehicle->photo;

        if ($request->hasFile('photo_file')) {
            $data['photo'] = PublicImageStorage::store(
                $request->file('photo_file'),
                'vehicles'
            );
        }

        unset($data['photo_file']);
        $vehicle->update($data);

        if ($anciennePhoto !== $vehicle->photo) {
            PublicImageStorage::delete($anciennePhoto);
        }

        return response()->json($vehicle);
    }

    // Supprimer un véhicule
    public function destroy(Vehicle $vehicle)
    {
        if ($vehicle->reservations()->exists()) {
            return response()->json([
                'message' => 'Ce véhicule possède des réservations et ne peut pas être supprimé.',
            ], 409);
        }

        $photo = $vehicle->photo;
        $vehicle->delete();
        PublicImageStorage::delete($photo);

        return response()->json([
            'message' => 'Vehicule supprime avec succes'
        ]);
    }

    // Règles de validation
    private function rules(?Vehicle $vehicle = null): array
    {
        $unique = Rule::unique('vehicles', 'immatriculation');

        if ($vehicle) {
            $unique->ignore($vehicle->id);
        }

        return [
            'marque' => 'required|string|max:255',
            'modele' => 'required|string|max:255',
            'immatriculation' => ['required', 'string', 'max:255', $unique],
            'annee' => 'required|integer|min:1900|max:2100',
            'couleur' => 'required|string|max:255',
            'categorie' => 'required|string|max:255',
            'carburant' => 'required|string|max:255',
            'nombre_places' => 'required|integer|min:1',
            'kilometrage' => 'required|integer|min:0',
            'prix_journalier' => 'required|numeric|min:0',
            'photo' => 'nullable|string|max:2048',
            'photo_file' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
            'statut' => 'required|in:disponible,loue,maintenance',
            'description' => 'nullable|string',
        ];
    }
}