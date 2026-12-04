<?php

namespace App\Support;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Str;

class PublicImageStorage
{
    public static function store(UploadedFile $image, string $scope): string
    {
        if (!in_array($scope, ['clients', 'users', 'vehicles'], true)) {
            throw new \InvalidArgumentException('Unsupported image scope.');
        }

        $directory = public_path("uploads/{$scope}");
        File::ensureDirectoryExists($directory);

        $extension = strtolower($image->guessExtension() ?? 'jpg');
        $filename = Str::uuid().'.'.$extension;
        $image->move($directory, $filename);

        return "/uploads/{$scope}/{$filename}";
    }

    public static function delete(?string $path): void
    {
        if (!$path) {
            return;
        }

        $relativePath = ltrim($path, '/');

        if (!preg_match('#^uploads/(clients|users|vehicles)/[A-Za-z0-9._-]+$#', $relativePath)) {
            return;
        }

        File::delete(public_path(str_replace('/', DIRECTORY_SEPARATOR, $relativePath)));
    }
}
