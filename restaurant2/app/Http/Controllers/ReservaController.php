<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use App\Models\Reserva;
use App\Models\Configuracion;
use App\Models\Mesa;
use App\Models\MesaBloqueo;
use App\Models\Cliente;
use App\Models\Tarifa;

class ReservaController extends Controller
{
    public function index()
    {
        $reservas = Reserva::sp_listareservas();
        return response()->json($reservas, 200);
    }

    public function monitor(Request $request)
    {
        $fecha = $request->query('fecha') ?: date('Y-m-d');

        if ($fecha == date('Y-m-d')) {
            Reserva::sp_liberar_no_asistidos();
        }

        $reservas = Reserva::sp_monitor_reservas($fecha, $request->query('idsede'));
        return response()->json($reservas, 200);
    }

    public function delCliente(string $idcliente)
    {
        $reservas = DB::select(
            "SELECT r.idreserva, r.codigo, r.fechareserva, r.horareserva, r.cantidadpersonas,
                    r.montoadelanto, r.estadoreserva, m.numero AS mesa, m.tipo, s.nombre AS sede
             FROM reserva r
             JOIN mesa m ON m.idmesa = r.idmesa
             JOIN sede s ON s.idsede = m.idsede
             WHERE r.idcliente = ?
             ORDER BY r.fechareserva DESC, r.horareserva DESC",
            [$idcliente]
        );
        return response()->json($reservas, 200);
    }

    public function store(Request $request)
    {
        try {
            $request->validate([
                'canal' => 'required|in:web,telefono',
                'idmesa' => 'required|exists:mesa,idmesa',
                'fechareserva' => 'required|date_format:Y-m-d',
                'horareserva' => 'required|date_format:H:i',
                'cantidadpersonas' => 'required|integer|min:1',
                'metodopago' => 'required|string|max:30',
                'idcliente' => 'required_if:canal,web|nullable|exists:cliente,idcliente',
                'nombrecliente' => 'required_if:canal,telefono|nullable|string|max:200',
                'dnicliente' => 'required_if:canal,telefono|nullable|digits:8',
                'idtrabajador' => 'nullable|exists:trabajador,idtrabajador',
            ], [
                'idmesa.required' => 'Elige una mesa.',
                'fechareserva.required' => 'Elige el día de la reserva.',
                'horareserva.required' => 'Elige la hora de la reserva.',
                'cantidadpersonas.required' => 'Indica la cantidad de personas.',
                'metodopago.required' => 'Elige el método de pago.',
                'nombrecliente.required_if' => 'Escribe el nombre del cliente.',
                'dnicliente.required_if' => 'Escribe el DNI del cliente.',
                'dnicliente.digits' => 'El DNI debe tener 8 dígitos.',
            ]);

            $hoy = date('Y-m-d');
            $fecha = $request->fechareserva;
            $hora = $request->horareserva;

            if ($request->canal == 'web' && !Configuracion::reservasWebAbiertas()) {
                return $this->error('Las reservas web no están disponibles por el momento. Inténtalo más tarde.', 403);
            }

            if ($request->canal == 'web' && $fecha <= $hoy) {
                return $this->error('Las reservas web se hacen con al menos 1 día de anticipación.');
            }
            if ($request->canal == 'web' && $fecha > date('Y-m-d', strtotime('+30 days'))) {
                return $this->error('Por la web puedes reservar hasta con 30 días de anticipación.');
            }
            if ($fecha < $hoy) {
                return $this->error('No se puede reservar en una fecha pasada.');
            }

            $metodosPermitidos = $request->canal == 'web' ? ['Yape', 'Plin', 'Tarjeta'] : ['Yape', 'Plin'];
            if (!in_array($request->metodopago, $metodosPermitidos)) {
                return $this->error('Método de pago no válido. Usa: ' . implode(', ', $metodosPermitidos) . '.');
            }

            if ($hora < '12:00' || $hora > '21:00') {
                return $this->error('El horario de reservas es de 12:00 a 21:00.');
            }

            $mesa = Mesa::find($request->idmesa);
            if ($mesa->estadomesa == 'mantenimiento') {
                return $this->error('La Mesa #' . $mesa->numero . ' está en mantenimiento.');
            }
            if (MesaBloqueo::where('idmesa', $mesa->idmesa)->where('fecha', $fecha)->exists()) {
                return $this->error('La Mesa #' . $mesa->numero . ' no está disponible ese día.');
            }
            if (Reserva::mesaOcupada($mesa->idmesa, $fecha)) {
                return $this->error('La Mesa #' . $mesa->numero . ' ya está reservada ese día.');
            }

            if ($request->cantidadpersonas > $mesa->capacidad) {
                return $this->error('La Mesa #' . $mesa->numero . ' es para máximo ' . $mesa->capacidad . ' personas.');
            }

            if ($mesa->tipo == 'familiar') {
                $minimo = Tarifa::capacidad('normal') + 1;
                if ($request->cantidadpersonas < $minimo) {
                    return $this->error('La mesa familiar es para grupos de ' . $minimo . ' a ' . $mesa->capacidad . ' personas.');
                }
            }

            if ($request->canal == 'web') {
                $cliente = Cliente::find($request->idcliente);
            } else {
                $cliente = Cliente::where('dni', $request->dnicliente)->first();
            }

            if ($cliente && $cliente->estadocliente != 1) {
                return $this->error('La cuenta de este cliente está desactivada. Debe acercarse a un local para reactivarla.', 403);
            }

            $tarifa = Tarifa::buscar($mesa->tipo, $request->cantidadpersonas);
            if (!$tarifa) {
                return $this->error('No hay una tarifa para esa cantidad de personas.');
            }

            $siguiente = Reserva::max('idreserva') + 1;
            $codigo = 'RES-' . str_pad($siguiente, 5, '0', STR_PAD_LEFT);

            $reserva = Reserva::create([
                'codigo' => $codigo,
                'idcliente' => $cliente ? $cliente->idcliente : null,
                'nombrecliente' => $cliente ? $cliente->nombres : $request->nombrecliente,
                'dnicliente' => $cliente ? $cliente->dni : $request->dnicliente,
                'idmesa' => $mesa->idmesa,
                'fechareserva' => $fecha,
                'horareserva' => $hora,
                'cantidadpersonas' => $request->cantidadpersonas,
                'montoadelanto' => $tarifa->monto,
                'metodopago' => $request->metodopago,
                'canal' => $request->canal,
                'estadoreserva' => 'confirmada',
                'idtrabajador' => $request->idtrabajador,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Reserva ' . $codigo . ' confirmada.',
                'data' => $reserva,
            ], 201);
        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'errors' => $e->errors(),
                'message' => $e->validator->errors()->first(),
            ], 422);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Ocurrió un error al registrar la reserva.',
                'error_detail' => $e->getMessage(),
            ], 500);
        }
    }

    public function cancelar(Request $request, string $id)
    {
        $reserva = Reserva::find($id);
        if (!$reserva) {
            return response()->json(['message' => 'Reserva no encontrada'], 404);
        }
        if ($reserva->estadoreserva != 'confirmada') {
            return $this->error('Solo se pueden cancelar reservas confirmadas.');
        }

        $reserva->update([
            'estadoreserva' => 'cancelada',
            'idtrabajador' => $request->idtrabajador ?? $reserva->idtrabajador,
        ]);

        if ($reserva->fechareserva <= date('Y-m-d')) {
            $mensaje = 'Reserva ' . $reserva->codigo . ' cancelada el mismo día: el adelanto de S/ ' . $reserva->montoadelanto . ' queda retenido.';
        } else {
            $mensaje = 'Reserva ' . $reserva->codigo . ' cancelada. Se registró el reembolso de S/ ' . $reserva->montoadelanto . '.';
        }

        return response()->json(['success' => true, 'message' => $mensaje], 200);
    }

    public function llegada(Request $request, string $id)
    {
        Reserva::sp_liberar_no_asistidos();

        $reserva = Reserva::find($id);
        if (!$reserva) {
            return response()->json(['message' => 'Reserva no encontrada'], 404);
        }
        if ($reserva->fechareserva != date('Y-m-d')) {
            return $this->error('Solo se registra la llegada de las reservas de hoy.');
        }
        if ($reserva->estadoreserva == 'no_asistio') {
            return $this->error('Pasaron más de 15 minutos de tolerancia: la mesa ya fue liberada.');
        }
        if ($reserva->estadoreserva != 'confirmada') {
            return $this->error('Esta reserva ya no está pendiente de llegada.');
        }

        $reserva->update([
            'estadoreserva' => 'asistio', 
            'horallegada' => date('H:i:s'),
            'idtrabajador' => $request->idtrabajador ?? $reserva->idtrabajador,
        ]);

        return response()->json(['success' => true, 'message' => 'Llegada registrada: abono de S/ ' . $reserva->montoadelanto . ' aplicado.'], 200);
    }

    private function error($mensaje, $codigo = 422)
    {
        return response()->json(['success' => false, 'message' => $mensaje], $codigo);
    }
}
