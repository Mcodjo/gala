<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Badge;
use App\Models\GameSession;
use App\Models\Progression;
use App\Models\Reponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class JoueurController extends Controller
{
    public function progression(Request $request, string $id): JsonResponse
    {
        $user = $this->moi($request, $id);
        $sessions = GameSession::where('user_id', $user->id)->whereNotNull('finished_at');
        $reponses = Reponse::whereIn('game_session_id', GameSession::where('user_id', $user->id)->pluck('id'));

        return response()->json([
            'joueur' => ['id' => $user->id, 'pseudo' => $user->pseudo, 'avatar' => $user->avatar ?? 'sky'],
            'score_total' => (int) Progression::where('user_id', $user->id)->sum('meilleur_score'),
            'parties' => $sessions->count(),
            'temps_moyen_ms' => (int) $reponses->avg('temps_ms'),
            'niveaux' => Progression::where('user_id', $user->id)->get(['niveau_id', 'meilleures_etoiles', 'meilleur_score']),
            'badges' => Badge::where('user_id', $user->id)->with('parcours:id,slug,nom')->get()
                ->map(fn ($b) => ['parcours' => $b->parcours->slug, 'nom' => $b->parcours->nom]),
        ]);
    }

    /** Modifie le pseudo et/ou la couleur d'avatar du joueur connecte. */
    public function modifier(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'pseudo' => ['sometimes', 'string', 'min:3', 'max:20', 'regex:/^[A-Za-z0-9_.]+$/', 'unique:users,pseudo,'.$user->id],
            'avatar' => ['sometimes', 'in:sky,lime,coral,violet,paper'],
        ]);
        if (isset($data['pseudo'])) {
            $data['name'] = $data['pseudo'];
        }
        $user->update($data);

        return response()->json(['joueur' => ['id' => $user->id, 'pseudo' => $user->pseudo, 'avatar' => $user->avatar]]);
    }

    public function exporter(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'pseudo' => $user->pseudo,
            'avatar' => $user->avatar,
            'email' => $user->email,
            'progressions' => Progression::where('user_id', $user->id)->get(),
            'parties' => GameSession::where('user_id', $user->id)->get(['id', 'niveau_id', 'statut', 'score', 'etoiles', 'finished_at']),
            'badges' => Badge::where('user_id', $user->id)->get(),
        ]);
    }

    public function supprimer(Request $request): JsonResponse
    {
        $user = $request->user();
        $user->tokens()->delete();
        $user->delete(); // les donnees liees partent en cascade

        return response()->json(['ok' => true]);
    }

    private function moi(Request $request, string $id)
    {
        $user = $request->user();
        abort_unless($id === 'me' || (int) $id === $user->id, 403);

        return $user;
    }
}
