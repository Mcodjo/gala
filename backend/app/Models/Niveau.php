<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Niveau extends Model
{
    protected $table = 'niveaux';
    protected $guarded = [];
    protected $casts = ['is_final' => 'boolean'];

    public function parcours(): BelongsTo
    {
        return $this->belongsTo(Parcours::class);
    }

    public function questions(): HasMany
    {
        return $this->hasMany(Question::class);
    }
}
