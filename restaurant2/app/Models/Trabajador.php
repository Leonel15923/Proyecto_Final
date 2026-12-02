<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Trabajador extends Model
{
    protected $table = 'trabajador';
    protected $primaryKey = 'idtrabajador';
    public $timestamps = false;

    protected $fillable = [
        'dni',
        'nombres',
        'telefono',
        'correo',
        'usuario',
        'clave',
        'cargo',
        'turno',
        'idsede',
        'estadotrabajador',
    ];

    protected $hidden = ['clave'];
}
