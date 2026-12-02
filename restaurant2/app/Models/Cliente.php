<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Cliente extends Model
{
    protected $table = 'cliente';
    protected $primaryKey = 'idcliente';
    public $timestamps = false;

    protected $fillable = [
        'dni',
        'nombres',
        'usuario_login',
        'telefono',
        'correo',
        'direccion',
        'clave',
        'fechasistema',
        'usuario',
        'estadocliente',
    ];

    protected $hidden = ['clave'];
}
