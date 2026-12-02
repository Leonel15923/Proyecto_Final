<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Tarifa;

class TarifaController extends Controller
{
    public function index()
    {
        $tarifas = Tarifa::orderBy('tipomesa')->orderBy('personasmax')->get();
        return response()->json($tarifas, 200);
    }

    public function update(Request $request, string $id)
    {
        $tarifa = Tarifa::find($id);
        if (!$tarifa) {
            return response()->json(['message' => 'Tarifa no encontrada'], 404);
        }

        if (!is_numeric($request->monto) || $request->monto < 0) {
            return response()->json(['success' => false, 'message' => 'El monto debe ser un número mayor o igual a 0.'], 422);
        }

        $tarifa->update(['monto' => $request->monto]);

        return response()->json(['success' => true, 'message' => 'Tarifa actualizada', 'data' => $tarifa], 200);
    }
}
