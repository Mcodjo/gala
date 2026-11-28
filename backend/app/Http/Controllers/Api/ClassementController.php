<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\ClassementService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ClassementController extends Controller
{
    public function index(Request $request, ClassementService $service): JsonResponse
    {
        $data = $request->validate([
            'periode' => ['nullable', 'in:'.implode(',', ClassementService::PERIODES)],
            'parcours' => ['nullable', 'string'],
        ]);
        $periode = $data['periode'] ?? 'semaine';

        $scores = $service->scores($periode, $data['parcours'] ?? null);
        $lignes = $service->lignes($scores);
        $moi = $scores->search(fn ($l) => $l['user_id'] === $request->user()->id);

        return response()->json([
            'periode' => $periode,
            'parcours' => $data['parcours'] ?? null,
            'classement' => $lignes->take(50)->values(),
            'moi' => $moi === false ? null : $lignes[$moi],
        ]);
    }
}
