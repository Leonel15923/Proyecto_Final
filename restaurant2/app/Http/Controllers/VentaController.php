<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use App\Models\Venta;
use App\Models\Reserva;
use App\Models\Mesa;

class VentaController extends Controller
{
    public function index(Request $request)
    {
        $desde = $request->query('desde') ?: date('Y-m-d');
        $hasta = $request->query('hasta') ?: date('Y-m-d');

        $sql = "SELECT v.idventa, v.fecha, v.tipo, v.cliente, v.detalle, v.metodopago, v.monto,
                       s.nombre AS sede, r.codigo AS codigoreserva, r.montoadelanto
                FROM venta v
                JOIN sede s ON s.idsede = v.idsede
                LEFT JOIN reserva r ON r.idreserva = v.idreserva
                WHERE DATE(v.fecha) BETWEEN ? AND ?";
        $parametros = [$desde, $hasta];

        if ($request->query('idsede')) {
            $sql .= " AND v.idsede = ?";
            $parametros[] = $request->query('idsede');
        }
        if ($request->query('tipo')) {
            $sql .= " AND v.tipo = ?";
            $parametros[] = $request->query('tipo');
        }

        $sql .= " ORDER BY v.fecha DESC, v.idventa DESC";

        return response()->json(DB::select($sql, $parametros), 200);
    }

    public function store(Request $request)
    {
        $tipos = ['reserva_consumo', 'venta_directa', 'pedido_recojo'];
        if (!in_array($request->tipo, $tipos)) {
            return $this->error('Tipo de operación no válido.');
        }
        if (!is_numeric($request->monto) || $request->monto <= 0) {
            return $this->error('El monto debe ser mayor a 0.');
        }
        if (!$request->metodopago) {
            return $this->error('Elige el método de pago.');
        }

        $datos = [
            'fecha' => date('Y-m-d H:i:s'),
            'tipo' => $request->tipo,
            'metodopago' => $request->metodopago,
            'monto' => $request->monto,
            'idtrabajador' => $request->idtrabajador,
        ];

        if ($request->tipo == 'reserva_consumo') {
            $reserva = Reserva::find($request->idreserva);
            if (!$reserva) {
                return $this->error('Reserva no encontrada.', 404);
            }
            if ($reserva->estadoreserva != 'asistio') {
                return $this->error('Primero registra la llegada del cliente.');
            }
            $yaPagada = Venta::where('idreserva', $reserva->idreserva)->where('tipo', 'reserva_consumo')->exists();
            if ($yaPagada) {
                return $this->error('La cuenta de esta reserva ya fue cobrada.');
            }
            if ($request->monto < $reserva->montoadelanto) {
                return $this->error('El total no puede ser menor que el adelanto ya pagado (S/ ' . $reserva->montoadelanto . ').');
            }

            $mesa = Mesa::find($reserva->idmesa);
            $datos['idsede'] = $mesa->idsede;
            $datos['idreserva'] = $reserva->idreserva;
            $datos['cliente'] = $reserva->nombrecliente;
            $datos['detalle'] = 'Mesa #' . $mesa->numero;
        } else {
            if (!$request->idsede) {
                return $this->error('Elige la sede.');
            }
            $datos['idsede'] = $request->idsede;
            $datos['cliente'] = $request->cliente ?: 'Cliente presencial';
            $datos['detalle'] = $request->detalle;
        }

        $venta = Venta::create($datos);

        return response()->json([
            'success' => true,
            'message' => 'Cobro registrado: S/ ' . number_format($venta->monto, 2),
            'data' => $venta,
        ], 201);
    }

    private function error($mensaje, $codigo = 422)
    {
        return response()->json(['success' => false, 'message' => $mensaje], $codigo);
    }
}
