<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ReporteController extends Controller
{
    public function index(Request $request)
    {
        $desde = $request->query('desde') ?: date('Y-m-d');
        $hasta = $request->query('hasta') ?: date('Y-m-d');
        $idsede = $request->query('idsede');

        $filtroVenta = '';
        $filtroReserva = '';
        $parametros = [$desde, $hasta];
        if ($idsede) {
            $filtroVenta = ' AND v.idsede = ?';
            $filtroReserva = ' AND m.idsede = ?';
            $parametros[] = $idsede;
        }

        $totales = DB::select(
            "SELECT
                COALESCE(SUM(CASE WHEN v.tipo <> 'reembolso' THEN v.monto ELSE 0 END), 0) AS ingresos,
                COALESCE(SUM(CASE WHEN v.tipo IN ('reserva_consumo', 'venta_directa') THEN v.monto ELSE 0 END), 0) AS salon,
                COALESCE(SUM(CASE WHEN v.tipo IN ('pedido_recojo', 'retencion_noshow', 'retencion_cancelacion') THEN v.monto ELSE 0 END), 0) AS web,
                COALESCE(SUM(CASE WHEN v.tipo = 'reembolso' THEN v.monto ELSE 0 END), 0) AS devoluciones,
                COALESCE(SUM(CASE WHEN v.tipo <> 'reembolso' THEN 1 ELSE 0 END), 0) AS operaciones
             FROM venta v
             WHERE DATE(v.fecha) BETWEEN ? AND ?" . $filtroVenta,
            $parametros
        )[0];

        $reservas = DB::select(
            "SELECT
                COUNT(*) AS total,
                COALESCE(SUM(r.estadoreserva = 'asistio'), 0) AS asistieron,
                COALESCE(SUM(r.estadoreserva = 'no_asistio'), 0) AS noasistieron,
                COALESCE(SUM(r.estadoreserva = 'cancelada'), 0) AS canceladas,
                COALESCE(SUM(r.estadoreserva = 'confirmada'), 0) AS pendientes
             FROM reserva r
             JOIN mesa m ON m.idmesa = r.idmesa
             WHERE r.fechareserva BETWEEN ? AND ?" . $filtroReserva,
            $parametros
        )[0];

        $filas = DB::select(
            "SELECT DATE(v.fecha) AS dia,
                    SUM(CASE WHEN v.tipo IN ('reserva_consumo', 'venta_directa') THEN v.monto ELSE 0 END) AS salon,
                    SUM(CASE WHEN v.tipo IN ('pedido_recojo', 'retencion_noshow', 'retencion_cancelacion') THEN v.monto ELSE 0 END) AS web
             FROM venta v
             WHERE DATE(v.fecha) BETWEEN ? AND ?" . $filtroVenta . "
             GROUP BY DATE(v.fecha)",
            $parametros
        );

        $porFecha = [];
        foreach ($filas as $fila) {
            $porFecha[$fila->dia] = $fila;
        }

        $porDia = [];
        $dia = $desde;
        while ($dia <= $hasta) {
            $porDia[] = [
                'fecha' => $dia,
                'salon' => isset($porFecha[$dia]) ? (float) $porFecha[$dia]->salon : 0,
                'web' => isset($porFecha[$dia]) ? (float) $porFecha[$dia]->web : 0,
            ];
            $dia = date('Y-m-d', strtotime($dia . ' +1 day'));
        }

        $porTipo = DB::select(
            "SELECT v.tipo, COUNT(*) AS cantidad, SUM(v.monto) AS total
             FROM venta v
             WHERE DATE(v.fecha) BETWEEN ? AND ?" . $filtroVenta . "
             GROUP BY v.tipo",
            $parametros
        );

        return response()->json([
            'totales' => $totales,
            'reservas' => $reservas,
            'porDia' => $porDia,
            'porTipo' => $porTipo,
        ], 200);
    }
}
