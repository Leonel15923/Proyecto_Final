<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Mesa;
use App\Models\MesaBloqueo;
use App\Models\Reserva;
use App\Models\Tarifa;

class MesaController extends Controller
{
    private function reservasPendientes($idmesa)
    {
        return Reserva::where('idmesa', $idmesa)
            ->where('fechareserva', '>=', date('Y-m-d'))
            ->where('estadoreserva', 'confirmada')
            ->orderBy('fechareserva')
            ->pluck('fechareserva');
    }

    public function index(Request $request)
    {
        $idsede = $request->query('idsede');
        $fecha = $request->query('fecha');

        if (!$idsede) {
            return response()->json(Mesa::orderBy('idsede')->orderBy('numero')->get(), 200);
        }

        if ($fecha) {
            $mesas = Reserva::sp_estado_mesas($fecha, $idsede);

            if (!$request->query('panel')) {
                foreach ($mesas as $mesa) {
                    unset($mesa->idreserva, $mesa->codigo, $mesa->nombrecliente, $mesa->horareserva);
                }
            }

            return response()->json($mesas, 200);
        }

        $mesas = Mesa::where('idsede', $idsede)->orderBy('numero')->get();
        foreach ($mesas as $mesa) {
            $mesa->pendientes = $this->reservasPendientes($mesa->idmesa);
        }
        return response()->json($mesas, 200);
    }

    public function store(Request $request)
    {
        if (!$request->idsede || !in_array($request->tipo, ['normal', 'familiar'])) {
            return response()->json(['success' => false, 'message' => 'Elige la sede y el tipo de mesa.'], 422);
        }

        $ultimoNumero = Mesa::where('idsede', $request->idsede)->max('numero');

        $mesa = Mesa::create([
            'idsede' => $request->idsede,
            'numero' => $ultimoNumero + 1,
            'tipo' => $request->tipo,
            'capacidad' => Tarifa::capacidad($request->tipo),
            'estadomesa' => 'activa',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Mesa #' . $mesa->numero . ' registrada.',
            'data' => $mesa,
        ], 201);
    }

    public function update(Request $request, string $id)
    {
        $mesa = Mesa::find($id);
        if (!$mesa) {
            return response()->json(['message' => 'Mesa no encontrada'], 404);
        }

        $pendientes = $this->reservasPendientes($mesa->idmesa);

        if ($request->tipo && $request->tipo != $mesa->tipo) {
            if (count($pendientes) > 0) {
                return response()->json([
                    'success' => false,
                    'message' => 'La Mesa #' . $mesa->numero . ' tiene reservas pendientes (' . implode(', ', $pendientes->toArray()) . '). Pásalas a otra mesa ' . $mesa->tipo . ' antes de cambiar el tipo.',
                ], 422);
            }
            $mesa->update([
                'tipo' => $request->tipo,
                'capacidad' => Tarifa::capacidad($request->tipo),
            ]);
            return response()->json(['success' => true, 'message' => 'Mesa #' . $mesa->numero . ' cambiada a mesa ' . $request->tipo . '.', 'data' => $mesa], 200);
        }

        if ($request->estadomesa == 'mantenimiento' || $request->estadomesa == 'activa') {
            $mesa->update(['estadomesa' => $request->estadomesa]);

            if ($request->estadomesa == 'activa') {
                $mensaje = 'La Mesa #' . $mesa->numero . ' terminó su mantenimiento y vuelve a estar habilitada.';
            } elseif (count($pendientes) > 0) {
                $mensaje = 'Mesa #' . $mesa->numero . ' en mantenimiento. Sus reservas ya registradas (' . implode(', ', $pendientes->toArray()) . ') se mantienen.';
            } else {
                $mensaje = 'Mesa #' . $mesa->numero . ' en mantenimiento: nadie podrá reservarla hasta que termine.';
            }

            return response()->json(['success' => true, 'message' => $mensaje, 'data' => $mesa], 200);
        }

        return response()->json(['success' => false, 'message' => 'No se indicó ningún cambio.'], 422);
    }

    // DELETE /api/mesas/{id}
    public function destroy(string $id)
    {
        $mesa = Mesa::find($id);
        if (!$mesa) {
            return response()->json(['message' => 'Mesa no encontrada'], 404);
        }

        $pendientes = $this->reservasPendientes($mesa->idmesa);
        if (count($pendientes) > 0) {
            return response()->json([
                'success' => false,
                'message' => 'La Mesa #' . $mesa->numero . ' tiene reservas pendientes (' . implode(', ', $pendientes->toArray()) . '). Cancélalas o pásalas a otra mesa antes de eliminarla.',
            ], 422);
        }

        try {
            MesaBloqueo::where('idmesa', $mesa->idmesa)->delete();
            $mesa->delete();
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'La Mesa #' . $mesa->numero . ' tiene historial de reservas y no se puede eliminar. Envíala a mantenimiento.',
            ], 422);
        }

        return response()->json(['success' => true, 'message' => 'Mesa #' . $mesa->numero . ' eliminada.'], 200);
    }

    public function bloquear(Request $request, string $id)
    {
        $mesa = Mesa::find($id);
        if (!$mesa) {
            return response()->json(['message' => 'Mesa no encontrada'], 404);
        }

        $fecha = $request->fecha;
        if (!$fecha || $fecha < date('Y-m-d')) {
            return response()->json(['success' => false, 'message' => 'Elige una fecha de hoy en adelante.'], 422);
        }

        if (Reserva::mesaOcupada($mesa->idmesa, $fecha)) {
            return response()->json(['success' => false, 'message' => 'La Mesa #' . $mesa->numero . ' tiene una reserva ese día. Cancélala antes de bloquear.'], 422);
        }

        $yaBloqueada = MesaBloqueo::where('idmesa', $mesa->idmesa)->where('fecha', $fecha)->exists();
        if ($yaBloqueada) {
            return response()->json(['success' => false, 'message' => 'La mesa ya está bloqueada ese día.'], 422);
        }

        MesaBloqueo::create([
            'idmesa' => $mesa->idmesa,
            'fecha' => $fecha,
            'motivo' => $request->motivo,
            'idtrabajador' => $request->idtrabajador,
        ]);

        return response()->json(['success' => true, 'message' => 'Mesa #' . $mesa->numero . ' bloqueada el ' . $fecha . '.'], 201);
    }

    public function desbloquear(Request $request, string $id)
    {
        $borradas = MesaBloqueo::where('idmesa', $id)->where('fecha', $request->fecha)->delete();

        if ($borradas == 0) {
            return response()->json(['success' => false, 'message' => 'La mesa no estaba bloqueada ese día.'], 404);
        }

        return response()->json(['success' => true, 'message' => 'Mesa desbloqueada.'], 200);
    }
}
