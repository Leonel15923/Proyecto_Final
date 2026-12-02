<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Configuracion;

class ConfiguracionController extends Controller
{
    public function estadoReservas()
    {
        return response()->json(['abiertas' => Configuracion::reservasWebAbiertas()], 200);
    }

    public function cambiarReservas(Request $request)
    {
        $abiertas = $request->abiertas ? true : false;
        Configuracion::guardar('reservas_web_abiertas', $abiertas ? '1' : '0');

        return response()->json([
            'success' => true,
            'abiertas' => $abiertas,
            'message' => $abiertas ? 'Reservas web reactivadas.' : 'Reservas web cerradas momentáneamente.',
        ], 200);
    }
}
