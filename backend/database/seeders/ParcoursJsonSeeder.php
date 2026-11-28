<?php

namespace Database\Seeders;

use App\Models\Niveau;
use App\Models\Parcours;
use App\Models\Question;
use Illuminate\Database\Seeder;

/**
 * Charge les parcours decrits dans database/seeders/data/*.json.
 * Format : {slug, nom, ordre, niveaux: [{titre, recit, questions: [{type, enonce, code, choix[4], explication, source}]}]}.
 * La bonne reponse est toujours le premier choix : l'ordre est melange par le serveur a chaque partie.
 */
class ParcoursJsonSeeder extends Seeder
{
    public function run(): void
    {
        foreach (glob(__DIR__.'/data/*.json') as $fichier) {
            $d = json_decode(file_get_contents($fichier), true, 512, JSON_THROW_ON_ERROR);
            $parcours = Parcours::updateOrCreate(['slug' => $d['slug']], ['nom' => $d['nom'], 'ordre' => $d['ordre']]);

            foreach ($d['niveaux'] as $i => $n) {
                $niveau = Niveau::updateOrCreate(
                    ['parcours_id' => $parcours->id, 'ordre' => $i + 1],
                    ['titre' => $n['titre'], 'recit' => $n['recit'], 'is_final' => false]
                );
                $niveau->questions()->delete();
                foreach ($n['questions'] as $q) {
                    Question::create([
                        'niveau_id' => $niveau->id, 'type' => $q['type'], 'enonce' => $q['enonce'], 'code' => $q['code'],
                        'choix' => $q['choix'], 'bonne_reponse' => 0, 'difficulte' => 'moyen',
                        'categorie' => $n['titre'], 'explication' => $q['explication'], 'source' => $q['source'] ?? $n['source'] ?? null,
                    ]);
                }
            }

            Niveau::updateOrCreate(
                ['parcours_id' => $parcours->id, 'ordre' => count($d['niveaux']) + 1],
                ['titre' => 'Défi final', 'recit' => 'Dix questions sur tout le parcours, trois vies.', 'is_final' => true]
            );
        }
    }
}
