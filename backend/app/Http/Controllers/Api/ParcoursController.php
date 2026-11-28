<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Parcours;
use App\Models\Progression;
use App\Services\GameEngine;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ParcoursController extends Controller
{
    public function index(Request $request, GameEngine $moteur): JsonResponse
    {
        $liste = Parcours::withCount('niveaux')->orderBy('ordre')->get()
            ->map(fn ($p) => [
                'id' => $p->id,
                'slug' => $p->slug,
                'nom' => $p->nom,
                'niveaux' => $p->niveaux_count,
                'debloque' => $moteur->parcoursDebloque($request->user(), $p),
                'prerequis' => $moteur->prerequis($p)?->nom, // parcours dont il faut reussir le defi final
            ]);

        return response()->json(['parcours' => $liste]);
    }

    public function show(Request $request, string $slug, GameEngine $moteur): JsonResponse
    {
        $parcours = Parcours::where('slug', $slug)->with('niveaux')->firstOrFail();
        $user = $request->user();
        $progressions = Progression::where('user_id', $user->id)
            ->whereIn('niveau_id', $parcours->niveaux->pluck('id'))->get()->keyBy('niveau_id');

        $niveaux = $parcours->niveaux->map(function ($n) use ($progressions, $moteur, $user) {
            $p = $progressions->get($n->id);

            return [
                'id' => $n->id,
                'ordre' => $n->ordre,
                'titre' => $n->titre,
                'recit' => $n->recit,
                'defi_final' => $n->is_final,
                'etoiles' => $p?->meilleures_etoiles ?? 0,
                'meilleur_score' => $p?->meilleur_score ?? 0,
                'debloque' => $moteur->estDebloque($user, $n),
            ];
        });

        return response()->json([
            'parcours' => [
                'id' => $parcours->id,
                'slug' => $parcours->slug,
                'nom' => $parcours->nom,
                'debloque' => $moteur->parcoursDebloque($user, $parcours),
                'prerequis' => $moteur->prerequis($parcours)?->nom,
            ],
            'niveaux' => $niveaux,
        ]);
    }
}
