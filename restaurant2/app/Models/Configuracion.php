<?php

namespace App\Models;

use Illuminate\Support\Facades\DB;

class Configuracion
{
    public static function obtener($clave)
    {
        return DB::table('configuracion')->where('clave', $clave)->value('valor');
    }

    public static function guardar($clave, $valor)
    {
        DB::table('configuracion')->updateOrInsert(['clave' => $clave], ['valor' => $valor]);
    }

    public static function reservasWebAbiertas()
    {
        return self::obtener('reservas_web_abiertas') !== '0';
    }
}
