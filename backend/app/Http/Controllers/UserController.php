<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Support\PublicImageStorage;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

class UserController extends Controller
{
    public function index()
    {
        return response()->json(
            User::query()
                ->latest()
                ->get(['id', 'name', 'email', 'role', 'photo', 'created_at'])
        );
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|max:255|unique:users,email',
            'password' => 'required|string|min:8',
            'role' => 'required|in:admin,client',
            'photo' => 'nullable|string|max:2048',
            'photo_file' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        if ($request->hasFile('photo_file')) {
            $data['photo'] = PublicImageStorage::store(
                $request->file('photo_file'),
                'users'
            );
        }

        unset($data['photo_file']);
        $data['password'] = Hash::make($data['password']);

        return response()->json(User::create($data), 201);
    }

    public function update(Request $request, User $user)
    {
        $data = $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'email' => [
                'sometimes',
                'required',
                'email',
                'max:255',
                Rule::unique('users', 'email')->ignore($user->id),
            ],
            'password' => 'nullable|string|min:8',
            'role' => 'sometimes|required|in:admin,agent,client',
            'photo' => 'sometimes|nullable|string|max:2048',
            'photo_file' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        if (
            $user->id === $request->user()->id
            && isset($data['role'])
            && $data['role'] !== 'admin'
        ) {
            return response()->json([
                'message' => 'Vous ne pouvez pas retirer votre propre rôle administrateur.',
            ], 422);
        }

        if (
            $user->role === 'admin'
            && isset($data['role'])
            && $data['role'] !== 'admin'
            && User::where('role', 'admin')->count() <= 1
        ) {
            return response()->json([
                'message' => 'Le dernier administrateur ne peut pas être rétrogradé.',
            ], 422);
        }

        $anciennePhoto = $user->photo;

        if ($request->hasFile('photo_file')) {
            $data['photo'] = PublicImageStorage::store(
                $request->file('photo_file'),
                'users'
            );
        }

        unset($data['photo_file']);

        if (empty($data['password'])) {
            unset($data['password']);
        } else {
            $data['password'] = Hash::make($data['password']);
        }

        $user->update($data);

        if ($anciennePhoto !== $user->photo) {
            PublicImageStorage::delete($anciennePhoto);
        }

        return response()->json($user->fresh());
    }

    public function destroy(Request $request, User $user)
    {
        if ($user->id === $request->user()->id) {
            return response()->json([
                'message' => 'Vous ne pouvez pas supprimer votre propre compte.',
            ], 422);
        }

        if ($user->role === 'admin' && User::where('role', 'admin')->count() <= 1) {
            return response()->json([
                'message' => 'Le dernier administrateur ne peut pas être supprimé.',
            ], 422);
        }

        if ($user->reservations()->exists()) {
            return response()->json([
                'message' => 'Cet utilisateur possède des réservations et ne peut pas être supprimé.',
            ], 409);
        }

        $photo = $user->photo;
        $user->delete();
        PublicImageStorage::delete($photo);

        return response()->noContent();
    }
}
