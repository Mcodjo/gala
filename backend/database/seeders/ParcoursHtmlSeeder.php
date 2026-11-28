<?php

namespace Database\Seeders;

use App\Models\Niveau;
use App\Models\Parcours;
use App\Models\Question;
use Illuminate\Database\Seeder;

class ParcoursHtmlSeeder extends Seeder
{
    public function run(): void
    {
        $parcours = Parcours::updateOrCreate(['slug' => 'html'], ['nom' => 'HTML', 'ordre' => 1]);

        // [titre, recit, [[type, enonce, code, choix[4], bonne, difficulte, explication], ...]]
        $niveaux = [
            ['Structure d\'une page', 'Lina ouvre son premier fichier index.html. Avant d\'écrire quoi que ce soit, elle doit comprendre le squelette d\'une page web.', [
                ['qcm', 'Quelle déclaration indique qu\'un document utilise HTML5 ?', null, ['<!DOCTYPE html>', '<html version="5">', '<doctype html5>', '<?html5?>'], 0, 'facile', 'En HTML5, la déclaration est simplement <!DOCTYPE html>.'],
                ['trou', 'Quelle balise contient les métadonnées de la page ?', "<html>\n  <______>\n    <title>Ma page</title>\n  </______>\n  <body></body>\n</html>", ['head', 'header', 'meta', 'top'], 0, 'facile', '<head> regroupe le titre, l\'encodage et les métadonnées.'],
                ['qcm', 'Où s\'affiche le contenu de la balise <title> ?', null, ['Dans l\'onglet du navigateur', 'En haut de la page, en gros', 'Dans le pied de page', 'Nulle part'], 0, 'facile', 'Le titre apparaît dans l\'onglet et dans les résultats de recherche.'],
                ['qcm', 'Quelle balise contient tout ce qui s\'affiche dans la page ?', null, ['<body>', '<head>', '<meta>', '<title>'], 0, 'facile', '<body> contient le contenu visible.'],
            ]],
            ['Titres et paragraphes', 'Lina veut structurer son texte : un grand titre, des sous-titres, des paragraphes lisibles.', [
                ['qcm', 'Quelle balise crée le titre principal d\'une page ?', null, ['<h1>', '<title>', '<head>', '<big>'], 0, 'facile', '<h1> est le titre de plus haut niveau.'],
                ['trou', 'Complète la balise de paragraphe.', "<______>Bonjour tout le monde</______>", ['p', 'para', 'text', 'paragraph'], 0, 'facile', '<p> définit un paragraphe.'],
                ['qcm', 'Combien de niveaux de titres existe-t-il en HTML ?', null, ['3', '6', '8', '10'], 1, 'moyen', 'De <h1> à <h6>, soit 6 niveaux.'],
                ['qcm', 'Quelle balise insere un retour à la ligne ?', null, ['<br>', '<lb>', '<break>', '<nl>'], 0, 'moyen', '<br> force un retour à la ligne, sans balise fermante.'],
            ]],
            ['Liens et images', 'Lina relie ses pages entre elles et ajoute le logo de son club de code.', [
                ['trou', 'Quel attribut contient l\'adresse du lien ?', '<a ______="https://codly.app">Accueil</a>', ['href', 'src', 'link', 'url'], 0, 'facile', 'href signifie hypertext reference.'],
                ['trou', 'Quel attribut indique le fichier de l\'image ?', '<img ______="logo.png" alt="Logo Codly">', ['src', 'href', 'file', 'path'], 0, 'facile', 'src est la source de l\'image.'],
                ['qcm', 'À quoi sert l\'attribut alt d\'une image ?', null, ['À décrire l\'image si elle ne se charge pas ou pour les lecteurs d\'écran', 'À changer la taille de l\'image', 'À ajouter une bordure', 'À rendre l\'image cliquable'], 0, 'moyen', 'alt rend l\'image accessible et sert de texte de secours.'],
                ['qcm', 'Quel attribut ouvre un lien dans un nouvel onglet ?', null, ['target="_blank"', 'new="true"', 'open="tab"', 'window="new"'], 0, 'moyen', 'target="_blank" ouvre le lien dans un nouvel onglet.'],
            ]],
            ['Listes et tableaux', 'Lina range ses idées dans des listes puis présente ses scores dans un tableau.', [
                ['qcm', 'Quelle balise crée une liste a puces ?', null, ['<ul>', '<ol>', '<li>', '<dl>'], 0, 'facile', '<ul> est une liste non ordonnée ; <ol> est numérotée.'],
                ['trou', 'Complète l\'élément de liste.', "<ul>\n  <______>Pommes</______>\n</ul>", ['li', 'item', 'ul', 'list'], 0, 'facile', 'Chaque élément est un <li>.'],
                ['qcm', 'Quelle balise définit une ligne d\'un tableau ?', null, ['<tr>', '<td>', '<th>', '<row>'], 0, 'moyen', '<tr> signifie table row.'],
                ['qcm', 'Quelle balise crée une cellule d\'en-tête ?', null, ['<th>', '<td>', '<thead>', '<head>'], 0, 'moyen', '<th> est une cellule d\'en-tête, en gras et centrée par défaut.'],
            ]],
            ['Formulaires', 'Lina ajoute un formulaire d\'inscription à son club. Chaque champ doit être clair et valide.', [
                ['trou', 'Quel type de champ vérifie une adresse e-mail ?', '<input type="______" name="email">', ['email', 'mail', 'text-email', 'address'], 0, 'facile', 'type="email" active la validation du format.'],
                ['qcm', 'Quelle balise associe une étiquette à un champ ?', null, ['<label>', '<legend>', '<caption>', '<name>'], 0, 'moyen', '<label for="..."> relie le texte au champ.'],
                ['qcm', 'Quel attribut empêche l\'envoi si le champ est vide ?', null, ['required', 'mandatory', 'notempty', 'check'], 0, 'moyen', 'required rend le champ obligatoire.'],
                ['qcm', 'Quel code crée un bouton d\'envoi ?', null, ['<button type="submit">', '<send>', '<input type="go">', '<submit>'], 0, 'moyen', 'Un bouton de type submit envoie le formulaire.'],
            ]],
        ];

        foreach ($niveaux as $i => [$titre, $recit, $questions]) {
            $niveau = Niveau::updateOrCreate(
                ['parcours_id' => $parcours->id, 'ordre' => $i + 1],
                ['titre' => $titre, 'recit' => $recit, 'is_final' => false]
            );
            $niveau->questions()->delete();
            foreach ($questions as [$type, $enonce, $code, $choix, $bonne, $difficulte, $explication]) {
                Question::create([
                    'niveau_id' => $niveau->id, 'type' => $type, 'enonce' => $enonce, 'code' => $code,
                    'choix' => $choix, 'bonne_reponse' => $bonne, 'difficulte' => $difficulte,
                    'categorie' => $titre, 'explication' => $explication,
                ]);
            }
        }

        Niveau::updateOrCreate(
            ['parcours_id' => $parcours->id, 'ordre' => count($niveaux) + 1],
            ['titre' => 'Défi final', 'recit' => 'Dix questions sur tout le parcours, trois vies.', 'is_final' => true]
        );
    }
}
