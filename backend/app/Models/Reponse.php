<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Reponse extends Model
{
    protected $guarded = [];
    protected $casts = ['correcte' => 'boolean', 'indice' => 'boolean'];
}
