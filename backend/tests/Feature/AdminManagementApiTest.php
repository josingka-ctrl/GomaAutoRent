<?php

namespace Tests\Feature;

use App\Models\Reservation;
use App\Models\User;
use App\Models\Vehicle;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AdminManagementApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_manage_clients_and_upload_a_client_photo(): void
    {
        $admin = $this->createUser('admin');
        $photoPath = null;

        try {
            $response = $this->actingAs($admin, 'sanctum')
                ->post('/api/clients', [
                    'name' => 'Client Test',
                    'email' => 'client@example.test',
                    'password' => 'password-123',
                    'photo_file' => UploadedFile::fake()->createWithContent(
                        'client.png',
                        file_get_contents(
                            base_path('../mobile/android/app/src/main/res/mipmap-mdpi/ic_launcher.png')
                        )
                    ),
                ]);

            $response->assertCreated()
                ->assertJsonPath('role', 'client');

            $clientId = $response->json('id');
            $photoPath = $response->json('photo');

            $this->assertStringStartsWith('/uploads/clients/', $photoPath);
            $this->assertFileExists(public_path(ltrim($photoPath, '/')));

            $this->putJson("/api/clients/{$clientId}", [
                'name' => 'Client Modifié',
                'email' => 'client@example.test',
            ])->assertOk()
                ->assertJsonPath('name', 'Client Modifié');

            $this->deleteJson("/api/clients/{$clientId}")
                ->assertNoContent();
        } finally {
            if ($photoPath) {
                File::delete(public_path(ltrim($photoPath, '/')));
            }
        }
    }

    public function test_admin_can_create_update_and_delete_reservations(): void
    {
        $admin = $this->createUser('admin');
        $client = $this->createUser('client', 'client@example.test');
        $vehicle = Vehicle::create([
            'marque' => 'Toyota',
            'modele' => 'RAV4',
            'immatriculation' => 'GMA-001',
            'annee' => 2024,
            'couleur' => 'Noir',
            'categorie' => 'SUV',
            'carburant' => 'Essence',
            'nombre_places' => 5,
            'kilometrage' => 10000,
            'prix_journalier' => 40,
            'statut' => 'disponible',
        ]);

        $debut = now()->addDays(4)->toDateString();
        $fin = now()->addDays(5)->toDateString();
        $payload = [
            'user_id' => $client->id,
            'vehicle_id' => $vehicle->id,
            'date_debut' => $debut,
            'date_fin' => $fin,
            'commentaire' => 'Essai',
        ];

        $response = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/reservations', $payload);

        $response->assertCreated()
            ->assertJsonPath('reservation.nombre_jours', 2)
            ->assertJsonPath('reservation.prix_total', '80.00');

        $reservationId = $response->json('reservation.id');

        $this->postJson('/api/reservations', $payload)
            ->assertUnprocessable();

        $this->putJson("/api/reservations/{$reservationId}", [
            ...$payload,
            'date_debut' => now()->addDays(8)->toDateString(),
            'date_fin' => now()->addDays(10)->toDateString(),
        ])->assertOk()
            ->assertJsonPath('reservation.nombre_jours', 3)
            ->assertJsonPath('reservation.prix_total', '120.00');

        $this->deleteJson("/api/reservations/{$reservationId}")
            ->assertNoContent();

        $this->assertDatabaseMissing('reservations', ['id' => $reservationId]);
    }

    public function test_admin_user_management_protects_the_last_admin(): void
    {
        $admin = $this->createUser('admin');
        $this->actingAs($admin, 'sanctum');

        $this->patchJson("/api/users/{$admin->id}", [
            'role' => 'client',
        ])->assertUnprocessable();

        $created = $this->postJson('/api/users', [
            'name' => 'Deuxième admin',
            'email' => 'second-admin@example.test',
            'password' => 'password-123',
            'role' => 'admin',
        ])->assertCreated();

        $this->deleteJson('/api/users/'.$created->json('id'))
            ->assertNoContent();
    }

    public function test_admin_can_upload_and_remove_a_vehicle_photo(): void
    {
        $admin = $this->createUser('admin');
        $photoPath = null;

        try {
            $response = $this->actingAs($admin, 'sanctum')
                ->post('/api/vehicles', [
                    'marque' => 'Nissan',
                    'modele' => 'X-Trail',
                    'immatriculation' => 'GMA-003',
                    'annee' => 2025,
                    'couleur' => 'Gris',
                    'categorie' => 'SUV',
                    'carburant' => 'Essence',
                    'nombre_places' => 5,
                    'kilometrage' => 5000,
                    'prix_journalier' => 50,
                    'statut' => 'disponible',
                    'photo_file' => UploadedFile::fake()->createWithContent(
                        'vehicle.png',
                        file_get_contents(
                            base_path('../mobile/android/app/src/main/res/mipmap-mdpi/ic_launcher.png')
                        )
                    ),
                ]);

            $response->assertCreated();
            $photoPath = $response->json('photo');
            $this->assertStringStartsWith('/uploads/vehicles/', $photoPath);
            $this->assertFileExists(public_path(ltrim($photoPath, '/')));

            $this->deleteJson('/api/vehicles/'.$response->json('id'))
                ->assertOk();
            $this->assertFileDoesNotExist(public_path(ltrim($photoPath, '/')));
        } finally {
            if ($photoPath) {
                File::delete(public_path(ltrim($photoPath, '/')));
            }
        }
    }

    public function test_client_reservations_are_scoped_to_the_authenticated_client(): void
    {
        $client = $this->createUser('client', 'client@example.test');
        $otherClient = $this->createUser('client', 'other@example.test');
        $vehicle = Vehicle::create([
            'marque' => 'Honda',
            'modele' => 'CR-V',
            'immatriculation' => 'GMA-002',
            'annee' => 2023,
            'couleur' => 'Blanc',
            'categorie' => 'SUV',
            'carburant' => 'Essence',
            'nombre_places' => 5,
            'kilometrage' => 20000,
            'prix_journalier' => 35,
            'statut' => 'disponible',
        ]);
        $payload = [
            'vehicle_id' => $vehicle->id,
            'date_debut' => now()->addDays(12)->toDateString(),
            'date_fin' => now()->addDays(13)->toDateString(),
        ];

        $response = $this->actingAs($client, 'sanctum')
            ->postJson('/api/reservations', $payload);

        $response->assertCreated()
            ->assertJsonPath('reservation.user_id', $client->id);

        $reservationId = $response->json('reservation.id');

        $this->postJson('/api/reservations', [
            ...$payload,
            'user_id' => $otherClient->id,
            'date_debut' => now()->addDays(20)->toDateString(),
            'date_fin' => now()->addDays(21)->toDateString(),
        ])->assertUnprocessable();

        $this->actingAs($otherClient, 'sanctum')
            ->getJson("/api/reservations/{$reservationId}")
            ->assertForbidden();

        $this->actingAs($client, 'sanctum')
            ->putJson("/api/reservations/{$reservationId}", [
                ...$payload,
                'date_debut' => now()->addDays(14)->toDateString(),
                'date_fin' => now()->addDays(15)->toDateString(),
            ])->assertOk();
    }

    private function createUser(string $role, string $email = 'admin@example.test'): User
    {
        return User::create([
            'name' => ucfirst($role).' Test',
            'email' => $email,
            'password' => Hash::make('password-123'),
            'role' => $role,
        ]);
    }
}
