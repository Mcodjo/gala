<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Badge;
use App\Models\GameSession;
use App\Models\Parcours;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ClassementController extends Controller
{
    /** Score d'un joueur = somme, par niveau, de son meilleur score sur la periode. */
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'periode' => ['nullable', 'in:semaine,mois,tout'],
            'parcours' => ['nullable', 'string'],
        ]);
        $periode = $data['periode'] ?? 'semaine';

        $requete = GameSession::query()->whereNotNull('finished_at')->with('user:id,pseudo');
        if ($periode === 'semaine') {
            $requete->where('finished_at', '>=', now()->startOfWeek());
        } elseif ($periode === 'mois') {
            $requete->where('finished_at', '>=', now()->startOfMonth());
        }
        if (! empty($data['parcours'])) {
            $parcours = Parcours::where('slug', $data['parcours'])->firstOrFail();
            $requete->whereHas('niveau', fn ($q) => $q->where('parcours_id', $parcours->id));
        }

        $scores = $requete->get()
            ->groupBy('user_id')
            ->map(function ($sessions) {
                $total = $sessions->groupBy('niveau_id')->sum(fn ($g) => $g->max('score'));

                return ['user_id' => $sessions->first()->user_id, 'pseudo' => $sessions->first()->user->pseudo, 'score' => $total];
            })
            ->sortByDesc('score')->values();

        $badges = Badge::selectRaw('user_id, count(*) as n')->groupBy('user_id')->pluck('n', 'user_id');
        $classement = $scores->map(fn ($l, $i) => [
            'rang' => $i + 1,
            'pseudo' => $l['pseudo'],
            'score' => $l['score'],
            'badges' => (int) ($badges[$l['user_id']] ?? 0),
        ]);

        $moi = $scores->search(fn ($l) => $l['user_id'] === $request->user()->id);

        return response()->json([
            'periode' => $periode,
            'classement' => $classement->take(50)->values(),
            'moi' => $moi === false ? null : $classement[$moi],
        ]);
    }
}
