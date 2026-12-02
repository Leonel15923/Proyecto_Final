<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Tarifa extends Model
{
    protected $table = 'tarifa';
    protected $primaryKey = 'idtarifa';
    public $timestamps = false;

    protected $fillable = [
        'tipomesa',
        'personasmax',
        'monto',
    ];

    public static function buscar($tipomesa, $personas)
    {
        return Tarifa::where('tipomesa', $tipomesa)
            ->where('personasmax', '>=', $personas)
            ->orderBy('personasmax')
            ->first();
    }

    public static function capacidad($tipomesa)
    {
        return Tarifa::where('tipomesa', $tipomesa)->max('personasmax');
    }
}
