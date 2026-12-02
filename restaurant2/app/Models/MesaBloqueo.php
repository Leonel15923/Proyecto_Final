<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class MesaBloqueo extends Model
{
    protected $table = 'mesa_bloqueo';
    protected $primaryKey = 'idbloqueo';
    public $timestamps = false;

    protected $fillable = [
        'idmesa',
        'fecha',
        'motivo',
        'idtrabajador',
    ];
}
