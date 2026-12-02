<?php

namespace App\Http\Controllers;

use App\Models\Sede;

class SedeController extends Controller
{
    public function index()
    {
        $sedes = Sede::where('estadosede', 1)->orderBy('idsede')->get();
        return response()->json($sedes, 200);
    }
}
