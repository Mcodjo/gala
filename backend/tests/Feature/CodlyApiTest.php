<?php

namespace Tests\Feature;

use App\Models\Niveau;
use App\Models\Question;
use App\Models\User;
use Database\Seeders\ParcoursJsonSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CodlyApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(ParcoursJsonSeeder::class);
        Carbon::setTestNow(Carbon::parse('2026-11-30 10:00:00'));
    }

    /** Niveau du parcours HTML (les autres parcours sont aussi charges). */
    private function niv(int $ordre): Niveau
    {
        return Niveau::where('ordre', $ordre)->whereHas('parcours', fn ($q) => $q->where('slug', 'html'))->firstOrFail();
    }

    private function joueur(string $pseudo = 'lina'): User
    {
        $u = User::create(['name' => $pseudo, 'pseudo' => $pseudo, 'email' => "$pseudo@test.dev", 'password' => 'motdepasse1']);
        Sanctum::actingAs($u);

        return $u;
    }

    /** Joue une partie complete ; $erreurs = nombre de mauvaises reponses volontaires, $ms = temps par reponse. */
    private function jouer(Niveau $niveau, int $erreurs = 0, int $ms = 5000, bool $indice = false): array
    {
        $depart = $this->postJson("/api/niveaux/{$niveau->id}/sessions")->assertCreated();
        $sid = $depart['session_id'];
        $dernier = null;
        foreach ($depart['questions'] as $i => $q) {
            $bonne = Question::find($q['id'])->bonne_reponse;
            $choix = $i < $erreurs ? ($bonne + 1) % 4 : $bonne;
            if ($indice && $i === 0) {
                $this->postJson("/api/sessions/$sid/indice", ['question_id' => $q['id']])->assertOk();
            }
            Carbon::setTestNow(now()->addMilliseconds($ms));
            $dernier = $this->postJson("/api/sessions/$sid/reponses", ['question_id' => $q['id'], 'choix_id' => $choix, 'temps_ms' => $ms]);
            $dernier->assertOk();
            if ($dernier['terminee']) {
                break;
            }
        }

        return $dernier->json();
    }

    public function test_inscription_connexion_et_deconnexion(): void
    {
        $r = $this->postJson('/api/register', ['pseudo' => 'kofi_dev', 'email' => 'k@test.dev', 'password' => 'motdepasse1'])->assertCreated();
        $this->assertNotEmpty($r['token']);
        $this->postJson('/api/register', ['pseudo' => 'kofi_dev', 'email' => 'x@test.dev', 'password' => 'motdepasse1'])->assertStatus(422);
        $this->postJson('/api/login', ['email' => 'k@test.dev', 'password' => 'faux'])->assertStatus(422);
        $this->postJson('/api/login', ['email' => 'k@test.dev', 'password' => 'motdepasse1'])->assertOk()->assertJsonStructure(['token']);
        $this->getJson('/api/parcours')->assertUnauthorized();
    }

    public function test_les_bonnes_reponses_ne_sont_jamais_envoyees(): void
    {
        $this->joueur();
        $niveau = $this->niv(1);
        $r = $this->postJson("/api/niveaux/{$niveau->id}/sessions")->assertCreated();
        $this->assertStringNotContainsString('bonne_reponse', $r->getContent());
        $this->assertCount(4, $r['questions'][0]['choix']);
    }

    public function test_niveaux_verrouilles_puis_debloques(): void
    {
        $this->joueur();
        $n1 = $this->niv(1);
        $n2 = $this->niv(2);
        $this->postJson("/api/niveaux/{$n2->id}/sessions")->assertForbidden();
        $fin = $this->jouer($n1);
        $this->assertSame(3, $fin['resume']['etoiles']);
        $this->postJson("/api/niveaux/{$n2->id}/sessions")->assertCreated();
        $this->getJson('/api/parcours/html')->assertOk()->assertJsonPath('niveaux.0.etoiles', 3)->assertJsonPath('niveaux.2.debloque', false);
    }

    public function test_etoiles_selon_le_pourcentage_les_indices_et_le_temps(): void
    {
        $this->joueur();
        $n1 = $this->niv(1); // 5 questions tirees dans la banque
        $this->assertSame(2, $this->jouer($n1, erreurs: 1)['resume']['etoiles']);   // 80 %
        $this->assertSame(1, $this->jouer($n1, erreurs: 2)['resume']['etoiles']);   // 60 %
        $this->assertSame(0, $this->jouer($n1, erreurs: 3)['resume']['etoiles']);   // 40 %
        $this->assertSame(2, $this->jouer($n1, ms: 15000)['resume']['etoiles']);    // 100 % mais lent
        $this->assertSame(1, $this->jouer($n1, indice: true)['resume']['etoiles']); // indice utilise
        // le meilleur resultat est conserve
        $this->getJson('/api/parcours/html')->assertJsonPath('niveaux.0.etoiles', 2);
    }

    public function test_pas_de_retour_arriere_ni_question_hors_ordre(): void
    {
        $this->joueur();
        $niveau = $this->niv(1);
        $r = $this->postJson("/api/niveaux/{$niveau->id}/sessions")->assertCreated();
        $sid = $r['session_id'];
        $this->postJson("/api/sessions/$sid/reponses", ['question_id' => $r['questions'][1]['id'], 'choix_id' => 0, 'temps_ms' => 1000])->assertStatus(422);
        $this->postJson("/api/sessions/$sid/reponses", ['question_id' => $r['questions'][0]['id'], 'choix_id' => 0, 'temps_ms' => 1000])->assertOk();
        $this->postJson("/api/sessions/$sid/reponses", ['question_id' => $r['questions'][0]['id'], 'choix_id' => 0, 'temps_ms' => 1000])->assertStatus(422);
    }

    public function test_anti_triche_chrono_et_hors_temps(): void
    {
        $this->joueur();
        $niveau = $this->niv(1);
        $r = $this->postJson("/api/niveaux/{$niveau->id}/sessions")->assertCreated();
        $q = $r['questions'][0];
        $bonne = Question::find($q['id'])->bonne_reponse;

        // le client pretend avoir repondu en 100 ms alors que 19 s se sont ecoulees : le temps serveur prime
        Carbon::setTestNow(now()->addSeconds(19));
        $rep = $this->postJson("/api/sessions/{$r['session_id']}/reponses", ['question_id' => $q['id'], 'choix_id' => $bonne, 'temps_ms' => 100])->assertOk();
        $this->assertTrue($rep['correcte']);
        $this->assertArrayNotHasKey('source', $rep); // les sources restent internes
        $this->assertLessThan(120, $rep['points']); // quasi aucun bonus de vitesse

        // hors temps : 30 s ecoulees, la bonne reponse ne compte pas
        $q2 = $r['questions'][1];
        Carbon::setTestNow(now()->addSeconds(30));
        $rep = $this->postJson("/api/sessions/{$r['session_id']}/reponses", ['question_id' => $q2['id'], 'choix_id' => Question::find($q2['id'])->bonne_reponse, 'temps_ms' => 100])->assertOk();
        $this->assertFalse($rep['correcte']);
        $this->assertTrue($rep['hors_temps']);
    }

    public function test_temps_ecoule_sans_reponse_compte_faux(): void
    {
        $this->joueur();
        $niveau = $this->niv(1);
        $r = $this->postJson("/api/niveaux/{$niveau->id}/sessions")->assertCreated();
        Carbon::setTestNow(now()->addSeconds(20));
        $rep = $this->postJson("/api/sessions/{$r['session_id']}/reponses", ['question_id' => $r['questions'][0]['id'], 'choix_id' => null, 'temps_ms' => 20000])->assertOk();
        $this->assertFalse($rep['correcte']);
    }

    public function test_defi_final_vies_indice_et_badge(): void
    {
        $this->joueur();
        $final = Niveau::where('is_final', true)->whereHas('parcours', fn ($q) => $q->where('slug', 'html'))->first();
        $this->postJson("/api/niveaux/{$final->id}/sessions")->assertForbidden();

        foreach (Niveau::where('is_final', false)->whereHas('parcours', fn ($q) => $q->where('slug', 'html'))->get() as $n) {
            $this->jouer($n);
        }
        $fin = $this->jouer($final, erreurs: 2);
        $this->assertTrue($fin['resume']['reussi']);
        $this->assertTrue($fin['resume']['nouveau_badge']);

        // trois erreurs : plus de vies, defi echoue
        $fin = $this->jouer($final, erreurs: 3);
        $this->assertFalse($fin['resume']['reussi']);
        $this->assertSame(0, $fin['vies']);
        $this->getJson('/api/joueurs/me/progression')->assertOk()->assertJsonCount(1, 'badges');
    }

    private function niveauDe(string $slug, int $ordre): Niveau
    {
        return Niveau::where('ordre', $ordre)->whereHas('parcours', fn ($q) => $q->where('slug', $slug))->firstOrFail();
    }

    public function test_css_est_verrouille_jusqu_au_defi_final_html(): void
    {
        $this->joueur();
        $liste = collect($this->getJson('/api/parcours')->assertOk()['parcours'])->keyBy('slug');
        $this->assertTrue($liste['html']['debloque']);
        $this->assertNull($liste['html']['prerequis']);
        $this->assertFalse($liste['css']['debloque']);
        $this->assertSame('HTML', $liste['css']['prerequis']);
        $this->assertFalse($liste['javascript']['debloque']);
        $this->assertSame('CSS', $liste['javascript']['prerequis']);

        $css1 = $this->niveauDe('css', 1);
        $this->postJson("/api/niveaux/{$css1->id}/sessions")->assertForbidden()
            ->assertJsonPath('message', "Termine d'abord le défi final de HTML pour débloquer CSS.");
        $this->getJson('/api/parcours/css')->assertOk()
            ->assertJsonPath('parcours.debloque', false)->assertJsonPath('niveaux.0.debloque', false);

        // terminer tous les niveaux HTML ne suffit pas : il faut reussir le defi final
        foreach (Niveau::where('is_final', false)->whereHas('parcours', fn ($q) => $q->where('slug', 'html'))->get() as $n) {
            $this->jouer($n);
        }
        $this->postJson("/api/niveaux/{$css1->id}/sessions")->assertForbidden();

        // un defi final rate ne debloque rien
        $final = Niveau::where('is_final', true)->whereHas('parcours', fn ($q) => $q->where('slug', 'html'))->first();
        $this->assertFalse($this->jouer($final, erreurs: 3)['resume']['reussi']);
        $this->postJson("/api/niveaux/{$css1->id}/sessions")->assertForbidden();

        // defi final reussi : CSS s'ouvre, JavaScript reste ferme
        $this->assertTrue($this->jouer($final, erreurs: 0)['resume']['reussi']);
        $this->postJson("/api/niveaux/{$css1->id}/sessions")->assertCreated();
        $this->getJson('/api/parcours/css')->assertJsonPath('parcours.debloque', true)->assertJsonPath('niveaux.0.debloque', true)->assertJsonPath('niveaux.1.debloque', false);
        $js1 = $this->niveauDe('javascript', 1);
        $this->postJson("/api/niveaux/{$js1->id}/sessions")->assertForbidden();
    }

    public function test_profil_modifiable_pseudo_et_avatar(): void
    {
        $r = $this->postJson('/api/register', ['pseudo' => 'kofi_dev', 'email' => 'k@test.dev', 'password' => 'motdepasse1'])->assertCreated();
        $this->assertSame('sky', $r['joueur']['avatar']);
        $this->postJson('/api/register', ['pseudo' => 'amina', 'email' => 'a@test.dev', 'password' => 'motdepasse1'])->assertCreated();
        Sanctum::actingAs(User::where('pseudo', 'kofi_dev')->first());

        $this->patchJson('/api/joueurs/me', ['avatar' => 'coral', 'pseudo' => 'Kofi.Dev'])->assertOk()
            ->assertJsonPath('joueur.avatar', 'coral')->assertJsonPath('joueur.pseudo', 'Kofi.Dev');
        $this->patchJson('/api/joueurs/me', ['avatar' => 'rose-fluo'])->assertStatus(422);
        $this->patchJson('/api/joueurs/me', ['pseudo' => 'amina'])->assertStatus(422);   // deja pris
        $this->patchJson('/api/joueurs/me', ['pseudo' => 'ab'])->assertStatus(422);      // trop court
        $this->patchJson('/api/joueurs/me', ['pseudo' => 'Kofi.Dev'])->assertOk();       // garder son propre pseudo est permis
        $this->getJson('/api/joueurs/me/progression')->assertJsonPath('joueur.avatar', 'coral');
    }

    public function test_parcours_expose_les_etoiles_pour_l_accueil(): void
    {
        $this->joueur();
        $this->jouer($this->niv(1)); // 3 etoiles
        $r = $this->getJson('/api/parcours')->assertOk();
        $html = collect($r['parcours'])->firstWhere('slug', 'html');
        $this->assertSame(3, $html['etoiles']);
        $this->assertSame(15, $html['etoiles_max']);
        $this->assertSame(1, $html['niveaux_reussis']);
        $this->assertSame(5, $html['niveaux_total']);
        $this->assertSame(3, $r['etoiles']);
        $this->assertSame(90, $r['etoiles_max']); // 6 langages x 5 niveaux x 3 etoiles
    }

    public function test_resultat_du_defi_final_donne_vies_et_rang(): void
    {
        $this->joueur();
        $html = fn ($q) => $q->where('slug', 'html');
        foreach (Niveau::where('is_final', false)->whereHas('parcours', $html)->get() as $n) {
            $this->jouer($n);
        }
        $final = Niveau::where('is_final', true)->whereHas('parcours', $html)->first();
        $fin = $this->jouer($final, erreurs: 1)['resume'];
        $this->assertSame(2, $fin['vies']);
        $this->assertSame(1, $fin['rang_semaine']);
        $depart = $this->postJson("/api/niveaux/{$final->id}/sessions")->assertCreated();
        $this->assertSame('HTML', $depart['niveau']['parcours']);
        $this->assertSame('html', $depart['niveau']['parcours_slug']);
    }

    public function test_classement_avatar_et_filtre_par_langage(): void
    {
        $u = $this->joueur('amina');
        $u->update(['avatar' => 'lime']);
        $this->jouer($this->niv(1));
        $r = $this->getJson('/api/classement?periode=semaine&parcours=html')->assertOk();
        $this->assertSame('lime', $r['classement'][0]['avatar']);
        $this->assertSame('html', $r['parcours']);
        $this->getJson('/api/classement?periode=semaine&parcours=css')->assertOk()->assertJsonCount(0, 'classement');
        $this->getJson('/api/classement?parcours=cobol')->assertNotFound();
    }

    public function test_classement_et_confidentialite_email(): void
    {
        $a = $this->joueur('amina');
        $this->jouer($this->niv(1));
        $b = $this->joueur('sika');
        $this->jouer($this->niv(1), erreurs: 2);

        $r = $this->getJson('/api/classement?periode=semaine')->assertOk();
        $this->assertSame('amina', $r['classement'][0]['pseudo']);
        $this->assertSame(2, $r['moi']['rang']);
        $this->assertStringNotContainsString('@', $r->getContent());
        // hors periode : une partie ancienne n'apparait pas dans la semaine
        \App\Models\GameSession::query()->update(['finished_at' => now()->subMonths(2)]);
        $this->getJson('/api/classement?periode=semaine')->assertJsonCount(0, 'classement');
        $this->getJson('/api/classement?periode=tout')->assertJsonCount(2, 'classement');
    }

    public function test_export_et_suppression_du_compte(): void
    {
        $u = $this->joueur();
        $this->jouer($this->niv(1));
        $this->getJson('/api/joueurs/me/export')->assertOk()->assertJsonPath('pseudo', 'lina');
        $this->getJson('/api/joueurs/999/progression')->assertForbidden();
        $this->deleteJson('/api/joueurs/me')->assertOk();
        $this->assertDatabaseMissing('users', ['id' => $u->id]);
        $this->assertDatabaseCount('game_sessions', 0);
    }
}
