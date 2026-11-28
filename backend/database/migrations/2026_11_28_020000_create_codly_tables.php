<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('pseudo', 20)->nullable()->unique()->after('name');
            $table->string('avatar', 12)->default('sky')->after('pseudo'); // couleur d'avatar : sky, lime, coral, violet, paper
        });

        Schema::create('parcours', function (Blueprint $table) {
            $table->id();
            $table->string('slug')->unique();
            $table->string('nom');
            $table->unsignedSmallInteger('ordre')->default(0);
            $table->timestamps();
        });

        Schema::create('niveaux', function (Blueprint $table) {
            $table->id();
            $table->foreignId('parcours_id')->constrained('parcours')->cascadeOnDelete();
            $table->unsignedSmallInteger('ordre');
            $table->string('titre');
            $table->text('recit')->nullable();
            $table->boolean('is_final')->default(false);
            $table->timestamps();
            $table->unique(['parcours_id', 'ordre']);
        });

        Schema::create('questions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('niveau_id')->constrained('niveaux')->cascadeOnDelete();
            $table->string('type'); // qcm | trou
            $table->text('enonce');
            $table->text('code')->nullable();
            $table->json('choix'); // 4 libelles, l'index sert d'identifiant
            $table->unsignedTinyInteger('bonne_reponse');
            $table->string('difficulte')->default('facile'); // facile | moyen | difficile
            $table->string('categorie')->nullable();
            $table->text('explication')->nullable();
            $table->string('source', 300)->nullable(); // page de documentation officielle
            $table->timestamps();
        });

        Schema::create('game_sessions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('niveau_id')->constrained('niveaux')->cascadeOnDelete();
            $table->string('statut')->default('en_cours'); // en_cours | terminee | echec
            $table->json('question_ids');
            $table->json('indices')->nullable(); // ids de questions pour lesquelles un indice a ete pris
            $table->unsignedSmallInteger('index_courant')->default(0);
            $table->unsignedBigInteger('question_started_ms');
            $table->unsignedTinyInteger('vies')->nullable();
            $table->unsignedInteger('score')->default(0);
            $table->unsignedSmallInteger('bonnes')->default(0);
            $table->unsignedInteger('duree_ms')->default(0);
            $table->unsignedTinyInteger('etoiles')->default(0);
            $table->timestamp('finished_at')->nullable();
            $table->timestamps();
        });

        Schema::create('reponses', function (Blueprint $table) {
            $table->id();
            $table->foreignId('game_session_id')->constrained('game_sessions')->cascadeOnDelete();
            $table->foreignId('question_id')->constrained()->cascadeOnDelete();
            $table->unsignedTinyInteger('choix_id')->nullable(); // null = temps ecoule
            $table->unsignedInteger('temps_ms');
            $table->boolean('correcte');
            $table->boolean('indice')->default(false);
            $table->unsignedInteger('points')->default(0);
            $table->timestamps();
        });

        Schema::create('progressions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('niveau_id')->constrained('niveaux')->cascadeOnDelete();
            $table->unsignedTinyInteger('meilleures_etoiles')->default(0);
            $table->unsignedInteger('meilleur_score')->default(0);
            $table->timestamps();
            $table->unique(['user_id', 'niveau_id']);
        });

        Schema::create('badges', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('parcours_id')->constrained('parcours')->cascadeOnDelete();
            $table->timestamps();
            $table->unique(['user_id', 'parcours_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('badges');
        Schema::dropIfExists('progressions');
        Schema::dropIfExists('reponses');
        Schema::dropIfExists('game_sessions');
        Schema::dropIfExists('questions');
        Schema::dropIfExists('niveaux');
        Schema::dropIfExists('parcours');
        Schema::table('users', fn (Blueprint $t) => $t->dropColumn(['pseudo', 'avatar']));
    }
};
