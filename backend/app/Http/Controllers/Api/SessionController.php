<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\GameSession;
use App\Models\Niveau;
use App\Models\Question;
use App\Services\GameEngine;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SessionController extends Controller
{
    public function demarrer(Request $request, Niveau $niveau, GameEngine $moteur): JsonResponse
    {
        $niveau->load('parcours');
        if (! $moteur->estDebloque($request->user(), $niveau)) {
            $prerequis = $moteur->prerequis($niveau->parcours);
            $message = ! $moteur->parcoursDebloque($request->user(), $niveau->parcours)
                ? "Termine d'abord le défi final de {$prerequis->nom} pour débloquer {$niveau->parcours->nom}."
                : 'Niveau verrouillé.';

            return response()->json(['message' => $message], 403);
        }

        $session = $moteur->demarrer($request->user(), $niveau);
        $questions = Question::whereIn('id', $session->question_ids)->get()->keyBy('id');

        // Les bonnes reponses ne quittent jamais le serveur ; l'ordre des choix est melange a chaque partie.
        $payload = collect($session->question_ids)->map(function ($id) use ($questions) {
            $q = $questions[$id];
            $choix = collect($q->choix)->map(fn ($label, $i) => ['id' => $i, 'label' => $label])->shuffle()->values();

            return [
                'id' => $q->id,
                'type' => $q->type,
                'enonce' => $q->enonce,
                'code' => $q->code,
                'difficulte' => $q->difficulte,
                'categorie' => $q->categorie,
                'choix' => $choix,
            ];
        });

        return response()->json([
            'session_id' => $session->id,
            'niveau' => ['id' => $niveau->id, 'titre' => $niveau->titre, 'defi_final' => $niveau->is_final, 'parcours' => $niveau->parcours->nom, 'parcours_slug' => $niveau->parcours->slug],
            'temps_limite_s' => GameEngine::TEMPS_LIMITE_S,
            'vies' => $session->vies,
            'questions' => $payload,
        ], 201);
    }

    public function repondre(Request $request, GameSession $session, GameEngine $moteur): JsonResponse
    {
        $this->verifier($request, $session);
        $data = $request->validate([
            'question_id' => ['required', 'integer'],
            'choix_id' => ['present', 'nullable', 'integer', 'between:0,3'], // null = temps ecoule
            'temps_ms' => ['required', 'integer', 'min:0'],
        ]);

        // Pas de retour arriere : seule la question courante peut recevoir une reponse.
        $attendue = $session->question_ids[$session->index_courant] ?? null;
        if ($attendue !== $data['question_id']) {
            return response()->json(['message' => 'Cette question n\'est pas la question courante.'], 422);
        }

        $question = Question::findOrFail($attendue);

        return response()->json($moteur->repondre($session, $question, $data['choix_id'], $data['temps_ms']));
    }

    /** Indice : elimine deux mauvaises reponses ; coute des points, ou une vie dans le defi final. */
    public function indice(Request $request, GameSession $session): JsonResponse
    {
        $this->verifier($request, $session);
        $data = $request->validate(['question_id' => ['required', 'integer']]);

        $attendue = $session->question_ids[$session->index_courant] ?? null;
        if ($attendue !== $data['question_id']) {
            return response()->json(['message' => 'Cette question n\'est pas la question courante.'], 422);
        }
        $indices = $session->indices ?? [];
        if (in_array($attendue, $indices, true)) {
            return response()->json(['message' => 'Indice deja utilise.'], 422);
        }
        if ($session->vies !== null && $session->vies <= 1) {
            return response()->json(['message' => 'Plus assez de vies pour un indice.'], 422);
        }

        $question = Question::findOrFail($attendue);
        $elimines = collect([0, 1, 2, 3])->reject(fn ($i) => $i === $question->bonne_reponse)->take(2)->values();

        $indices[] = $attendue;
        $session->indices = $indices;
        if ($session->vies !== null) {
            $session->vies -= 1;
        }
        $session->save();

        return response()->json(['elimines' => $elimines, 'vies' => $session->vies]);
    }

    private function verifier(Request $request, GameSession $session): void
    {
        abort_unless($session->user_id === $request->user()->id, 403);
        abort_unless($session->statut === 'en_cours', 422, 'Partie terminee.');
    }
}
