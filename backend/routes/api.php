<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ClassementController;
use App\Http\Controllers\Api\JoueurController;
use App\Http\Controllers\Api\ParcoursController;
use App\Http\Controllers\Api\SessionController;
use Illuminate\Support\Facades\Route;

Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/parcours', [ParcoursController::class, 'index']);
    Route::get('/parcours/{slug}', [ParcoursController::class, 'show']);

    Route::post('/niveaux/{niveau}/sessions', [SessionController::class, 'demarrer']);
    Route::post('/sessions/{session}/reponses', [SessionController::class, 'repondre']);
    Route::post('/sessions/{session}/indice', [SessionController::class, 'indice']);

    Route::get('/classement', [ClassementController::class, 'index']);

    Route::get('/joueurs/me/export', [JoueurController::class, 'exporter']);
    Route::patch('/joueurs/me', [JoueurController::class, 'modifier']);
    Route::delete('/joueurs/me', [JoueurController::class, 'supprimer']);
    Route::get('/joueurs/{id}/progression', [JoueurController::class, 'progression']);
});
