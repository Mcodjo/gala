<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Question extends Model
{
    protected $guarded = [];
    protected $casts = ['choix' => 'array'];

    public function niveau(): BelongsTo
    {
        return $this->belongsTo(Niveau::class);
    }
}
