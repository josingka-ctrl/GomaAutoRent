<?php

namespace App\Http\Controllers;

use App\Models\Vehicle;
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

        $vehicle->update($data);

        return response()->json($vehicle);
    }

    // Supprimer un véhicule
    public function destroy(Vehicle $vehicle)
    {
        $vehicle->delete();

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
            'photo' => 'nullable|string|max:255',
            'statut' => 'required|in:disponible,loue,maintenance',
            'description' => 'nullable|string',
        ];
    }
}