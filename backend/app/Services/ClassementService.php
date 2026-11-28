<?php

namespace App\Services;

use App\Models\Badge;
use App\Models\GameSession;
use App\Models\Parcours;
use Illuminate\Support\Collection;

/** Calcule le classement : somme, par niveau, du meilleur score de chaque joueur sur la periode. */
class ClassementService
{
    public const PERIODES = ['semaine', 'mois', 'tout'];

    /** @return Collection<int, array{user_id:int,pseudo:string,avatar:string,score:int}> trie par score decroissant */
    public function scores(string $periode = 'semaine', ?string $slugParcours = null): Collection
    {
        $requete = GameSession::query()->whereNotNull('finished_at')->with('user:id,pseudo,avatar');
        if ($periode === 'semaine') {
            $requete->where('finished_at', '>=', now()->startOfWeek());
        } elseif ($periode === 'mois') {
            $requete->where('finished_at', '>=', now()->startOfMonth());
        }
        if ($slugParcours) {
            $parcours = Parcours::where('slug', $slugParcours)->firstOrFail();
            $requete->whereHas('niveau', fn ($q) => $q->where('parcours_id', $parcours->id));
        }

        return $requete->get()
            ->groupBy('user_id')
            ->map(fn ($sessions) => [
                'user_id' => $sessions->first()->user_id,
                'pseudo' => $sessions->first()->user->pseudo,
                'avatar' => $sessions->first()->user->avatar ?? 'sky',
                'score' => (int) $sessions->groupBy('niveau_id')->sum(fn ($g) => $g->max('score')),
            ])
            ->sortByDesc('score')->values();
    }

    /** Rang (1 = premier) du joueur, ou null s'il n'a pas joue sur la periode. */
    public function rang(int $userId, string $periode = 'semaine', ?string $slugParcours = null): ?int
    {
        $i = $this->scores($periode, $slugParcours)->search(fn ($l) => $l['user_id'] === $userId);

        return $i === false ? null : $i + 1;
    }

    /** @return Collection<int, array{rang:int,pseudo:string,avatar:string,score:int,badges:int}> */
    public function lignes(Collection $scores): Collection
    {
        $badges = Badge::selectRaw('user_id, count(*) as n')->groupBy('user_id')->pluck('n', 'user_id');

        return $scores->map(fn ($l, $i) => [
            'rang' => $i + 1,
            'pseudo' => $l['pseudo'],
            'avatar' => $l['avatar'],
            'score' => $l['score'],
            'badges' => (int) ($badges[$l['user_id']] ?? 0),
        ]);
    }
}
