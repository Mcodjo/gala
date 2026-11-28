<?php

namespace App\Services;

use App\Models\Badge;
use App\Models\GameSession;
use App\Models\Niveau;
use App\Models\Parcours;
use App\Models\Progression;
use App\Models\Question;
use App\Models\Reponse;
use App\Models\User;

/**
 * Regles du jeu, toutes calculees cote serveur.
 */
class GameEngine
{
    public function __construct(private ClassementService $classement)
    {
    }

    public const TEMPS_LIMITE_S = 20;
    public const TOLERANCE_MS = 2000;
    public const VIES_DEFI_FINAL = 3;
    public const QUESTIONS_DEFI_FINAL = 10;
    public const QUESTIONS_PAR_NIVEAU = 5;

    /** Parcours qu'il faut avoir termine (defi final reussi, donc badge) avant celui-ci, ou null pour le premier. */
    public function prerequis(Parcours $parcours): ?Parcours
    {
        return Parcours::where('ordre', '<', $parcours->ordre)->orderByDesc('ordre')->first();
    }

    /** Un parcours est ouvert si le defi final du precedent est reussi (badge obtenu). Le premier est toujours ouvert. */
    public function parcoursDebloque(User $user, Parcours $parcours): bool
    {
        $precedent = $this->prerequis($parcours);

        return $precedent === null
            || Badge::where('user_id', $user->id)->where('parcours_id', $precedent->id)->exists();
    }

    /** Un niveau est debloque si son parcours l'est et si le precedent a au moins 1 etoile ; le defi final demande tous les niveaux. */
    public function estDebloque(User $user, Niveau $niveau): bool
    {
        if (! $this->parcoursDebloque($user, $niveau->parcours)) {
            return false;
        }
        $niveaux = $niveau->parcours->niveaux()->get();
        $etoiles = Progression::where('user_id', $user->id)
            ->whereIn('niveau_id', $niveaux->pluck('id'))
            ->pluck('meilleures_etoiles', 'niveau_id');

        if ($niveau->is_final) {
            return $niveaux->where('is_final', false)->every(fn ($n) => ($etoiles[$n->id] ?? 0) >= 1);
        }
        $precedent = $niveaux->where('is_final', false)->where('ordre', '<', $niveau->ordre)->last();

        return $precedent === null || ($etoiles[$precedent->id] ?? 0) >= 1;
    }

    public function demarrer(User $user, Niveau $niveau): GameSession
    {
        if ($niveau->is_final) {
            $ids = Question::whereIn('niveau_id', $niveau->parcours->niveaux()->where('is_final', false)->pluck('id'))
                ->inRandomOrder()->limit(self::QUESTIONS_DEFI_FINAL)->pluck('id')->all();
        } else {
            $ids = $niveau->questions()->inRandomOrder()->limit(self::QUESTIONS_PAR_NIVEAU)->pluck('id')->all();
        }

        return GameSession::create([
            'user_id' => $user->id,
            'niveau_id' => $niveau->id,
            'question_ids' => $ids,
            'indices' => [],
            'question_started_ms' => now()->getTimestampMs(),
            'vies' => $niveau->is_final ? self::VIES_DEFI_FINAL : null,
        ]);
    }

    /** Temps retenu : jamais plus rapide que ce que le serveur a mesure (moins une tolerance reseau). */
    public function tempsEffectif(GameSession $session, int $tempsClientMs): int
    {
        $ecoule = max(0, now()->getTimestampMs() - $session->question_started_ms);

        return max($tempsClientMs, $ecoule - self::TOLERANCE_MS);
    }

    public function points(bool $correcte, int $tempsMs, bool $indice): int
    {
        if (! $correcte) {
            return 0;
        }
        $limite = self::TEMPS_LIMITE_S * 1000;
        $bonus = (int) round(100 * max(0, 1 - $tempsMs / $limite));
        $points = 100 + $bonus;

        return $indice ? intdiv($points, 2) : $points;
    }

    public function etoiles(int $bonnes, int $total, bool $indices, int $tempsMoyenMs): int
    {
        $ratio = $total > 0 ? $bonnes / $total : 0;
        if ($ratio < 0.6) {
            return 0;
        }
        if ($indices) {
            return 1;
        }
        if ($ratio >= 1 && $tempsMoyenMs <= 10000) {
            return 3;
        }

        return $ratio >= 0.8 ? 2 : 1;
    }

    /** Enregistre une reponse ; renvoie le detail a renvoyer au client. */
    public function repondre(GameSession $session, Question $question, ?int $choixId, int $tempsClientMs): array
    {
        $temps = $this->tempsEffectif($session, $tempsClientMs);
        $horsTemps = $temps > self::TEMPS_LIMITE_S * 1000 + self::TOLERANCE_MS;
        $correcte = ! $horsTemps && $choixId === $question->bonne_reponse;
        $indice = in_array($question->id, $session->indices ?? [], true);
        $points = $this->points($correcte, $temps, $indice);

        Reponse::create([
            'game_session_id' => $session->id,
            'question_id' => $question->id,
            'choix_id' => $choixId,
            'temps_ms' => $temps,
            'correcte' => $correcte,
            'indice' => $indice,
            'points' => $points,
        ]);

        $session->score += $points;
        $session->bonnes += $correcte ? 1 : 0;
        $session->duree_ms += $temps;
        $session->index_courant += 1;
        $session->question_started_ms = now()->getTimestampMs();
        if ($session->vies !== null && ! $correcte) {
            $session->vies -= 1;
        }

        $total = count($session->question_ids);
        $plusDeVies = $session->vies !== null && $session->vies <= 0;
        $terminee = $plusDeVies || $session->index_courant >= $total;
        $resume = null;

        if ($terminee) {
            $resume = $this->terminer($session, $total, $plusDeVies);
        }
        $session->save();

        if ($resume !== null) {
            $resume['vies'] = $session->vies;
            $resume['rang_semaine'] = $this->classement->rang($session->user_id, 'semaine');
        }

        return [
            'correcte' => $correcte,
            'hors_temps' => $horsTemps,
            'bonne_reponse' => $question->bonne_reponse,
            'explication' => $question->explication,
            'points' => $points,
            'vies' => $session->vies,
            'terminee' => $terminee,
            'resume' => $resume,
        ];
    }

    private function terminer(GameSession $session, int $total, bool $plusDeVies): array
    {
        $niveau = $session->niveau;
        $repondues = max(1, $session->index_courant);
        $moyenne = intdiv($session->duree_ms, $repondues);
        $avecIndice = ! empty($session->indices);
        $reussi = false;
        $etoiles = 0;
        $badge = false;

        if ($niveau->is_final) {
            $reussi = ! $plusDeVies;
            $etoiles = $reussi ? 3 : 0;
        } else {
            $etoiles = $this->etoiles($session->bonnes, $total, $avecIndice, $moyenne);
            $reussi = $etoiles >= 1;
        }

        $session->statut = $reussi ? 'terminee' : 'echec';
        $session->etoiles = $etoiles;
        $session->finished_at = now();

        $progression = Progression::firstOrCreate(
            ['user_id' => $session->user_id, 'niveau_id' => $niveau->id]
        );
        $progression->meilleures_etoiles = max((int) $progression->meilleures_etoiles, $etoiles);
        $progression->meilleur_score = max((int) $progression->meilleur_score, $session->score);
        $progression->save();

        if ($niveau->is_final && $reussi) {
            $badge = Badge::firstOrCreate(['user_id' => $session->user_id, 'parcours_id' => $niveau->parcours_id])->wasRecentlyCreated;
        }

        return [
            'score' => $session->score,
            'bonnes' => $session->bonnes,
            'total' => $total,
            'duree_ms' => $session->duree_ms,
            'etoiles' => $etoiles,
            'reussi' => $reussi,
            'nouveau_badge' => $badge,
        ];
    }
}
