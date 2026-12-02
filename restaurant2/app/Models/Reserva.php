<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

class Reserva extends Model
{
    protected $table = 'reserva';
    protected $primaryKey = 'idreserva';
    public $timestamps = false;

    protected $fillable = [
        'codigo',
        'idcliente',
        'nombrecliente',
        'dnicliente',
        'idmesa',
        'fechareserva',
        'horareserva',
        'cantidadpersonas',
        'montoadelanto',
        'metodopago',
        'canal', 
        'estadoreserva', 
        'horallegada',
        'idtrabajador',
    ];


    public static function sp_listareservas()
    {
        return DB::select('CALL Listareservas()');
    }

    public static function sp_estado_mesas($fecha, $idsede)
    {
        return DB::select('CALL sp_estado_mesas(?, ?)', [$fecha, $idsede]);
    }

    public static function sp_monitor_reservas($fecha, $idsede)
    {
        return DB::select('CALL sp_monitor_reservas(?, ?)', [$fecha, $idsede]);
    }

    public static function sp_liberar_no_asistidos()
    {
        return DB::select('CALL sp_liberar_no_asistidos()');
    }

    public static function mesaOcupada($idmesa, $fecha)
    {
        return Reserva::where('idmesa', $idmesa)
            ->where('fechareserva', $fecha)
            ->whereIn('estadoreserva', ['confirmada', 'asistio'])
            ->exists();
    }
}
