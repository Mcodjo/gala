<?php

namespace Tests\Feature;

use App\Models\Niveau;
use App\Models\Parcours;
use App\Models\Question;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ContenuTest extends TestCase
{
    use RefreshDatabase;

    public function test_tous_les_parcours_sont_complets_et_coherents(): void
    {
        $this->seed(DatabaseSeeder::class);
        $this->assertSame(['html', 'css', 'javascript', 'php', 'sql', 'python'], Parcours::orderBy('ordre')->pluck('slug')->all());

        foreach (Parcours::with('niveaux.questions')->get() as $p) {
            $this->assertCount(6, $p->niveaux, "{$p->slug}: 5 niveaux + defi final");
            $this->assertTrue($p->niveaux->last()->is_final, $p->slug);
            foreach ($p->niveaux->where('is_final', false) as $n) {
                $this->assertGreaterThanOrEqual(24, $n->questions->count(), "{$p->slug}/{$n->titre}");
                foreach ($n->questions as $q) {
                    $this->assertCount(4, $q->choix);
                    $this->assertCount(4, array_unique($q->choix), "{$p->slug}: choix en double dans « {$q->enonce} »");
                    $this->assertContains($q->bonne_reponse, [0, 1, 2, 3]);
                    $this->assertGreaterThan(40, mb_strlen((string) $q->explication), "{$p->slug}: explication trop courte pour « {$q->enonce} »");
                    $this->assertStringStartsNotWith('La bonne réponse est', (string) $q->explication, "{$p->slug}: explication générique pour « {$q->enonce} »");
                    $this->assertStringStartsWith('https://', (string) $q->source, "{$p->slug}: question sans source officielle : {$q->enonce}");
                    if ($q->type === 'trou') {
                        $this->assertStringContainsString('______', $q->code, "{$p->slug}: trou sans zone a remplir");
                    }
                }
            }
        }
    }

    public function test_au_moins_700_questions_au_total(): void
    {
        $this->seed(DatabaseSeeder::class);
        $this->assertGreaterThanOrEqual(700, Question::count());
        $this->assertSame(6, Parcours::count());
    }

    public function test_le_defi_final_d_un_parcours_n_utilise_que_ses_questions(): void
    {
        $this->seed(DatabaseSeeder::class);
        Sanctum::actingAs(User::create(['name' => 'a', 'pseudo' => 'ana', 'email' => 'a@t.dev', 'password' => 'motdepasse1']));
        $sql = Parcours::where('slug', 'sql')->first();
        foreach ($sql->niveaux->where('is_final', false) as $n) {
            $d = $this->postJson("/api/niveaux/{$n->id}/sessions")->assertCreated();
            foreach ($d['questions'] as $q) {
                $rep = $this->postJson("/api/sessions/{$d['session_id']}/reponses", [
                    'question_id' => $q['id'], 'choix_id' => Question::find($q['id'])->bonne_reponse, 'temps_ms' => 3000,
                ])->assertOk();
            }
        }
        $final = Niveau::where('parcours_id', $sql->id)->where('is_final', true)->first();
        $d = $this->postJson("/api/niveaux/{$final->id}/sessions")->assertCreated();
        $this->assertCount(10, $d['questions']);
        $niveauxSql = $sql->niveaux->pluck('id');
        foreach ($d['questions'] as $q) {
            $this->assertTrue($niveauxSql->contains(Question::find($q['id'])->niveau_id));
        }
    }
}
