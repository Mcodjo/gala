<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Badge extends Model
{
    protected $guarded = [];

    public function parcours(): BelongsTo
    {
        return $this->belongsTo(Parcours::class);
    }
}
