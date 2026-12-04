
<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

use App\Http\Controllers\AuthController;
use App\Http\Controllers\VehicleController;
use App\Http\Controllers\ReservationController;
use App\Http\Controllers\DashboardController;
use App\Http\Controllers\ClientController;
use App\Http\Controllers\StatistiqueController;
use App\Http\Controllers\UserController;

/*
|--------------------------------------------------------------------------
| ROUTES PUBLIQUES
|--------------------------------------------------------------------------
*/

// Inscription
Route::post('/register', [
    AuthController::class,
    'register'
]);

// Connexion
Route::post('/login', [
    AuthController::class,
    'login'
]);

// Consultation des véhicules
Route::apiResource(
    'vehicles',
    VehicleController::class
)->only(['index', 'show']);


/*
|--------------------------------------------------------------------------
| ROUTES DES UTILISATEURS AUTHENTIFIES
|--------------------------------------------------------------------------
*/

Route::middleware('auth:sanctum')->group(function () {

    // Utilisateur connecté
    Route::get('/user', function (Request $request) {
        return $request->user();
    });

    // Profil utilisateur
    Route::get('/profile', [
        AuthController::class,
        'profile'
    ]);

    // Déconnexion
    Route::post('/logout', [
        AuthController::class,
        'logout'
    ]);

    Route::apiResource('reservations', ReservationController::class)
        ->only(['index', 'store', 'show', 'update', 'destroy']);

});


/*
|--------------------------------------------------------------------------
| ROUTES RESERVEES AUX ADMINISTRATEURS
|--------------------------------------------------------------------------
*/

Route::middleware([
    'auth:sanctum',
    'admin'
])->group(function () {

    // Tableau de bord administrateur
    Route::get('/dashboard', [
        DashboardController::class,
        'index'
    ]);

    // Gestion des véhicules
    Route::apiResource(
        'vehicles',
        VehicleController::class
    )->only([
        'store',
        'update',
        'destroy'
    ]);

    // Modification du statut des réservations
    Route::patch('/reservations/{reservation}/statut', [
        ReservationController::class,
        'updateStatus'
    ]);

    // Gestion des clients
    Route::apiResource('clients', ClientController::class)
        ->only(['index', 'store', 'show', 'update', 'destroy']);

    // Gestion des utilisateurs et de leurs rôles
    Route::apiResource('users', UserController::class)
        ->except(['show']);

    // Statistiques détaillées
    Route::get('/statistiques', [
        StatistiqueController::class,
        'index'
    ]);

});
