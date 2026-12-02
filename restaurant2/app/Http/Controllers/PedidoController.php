<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Plato;
use App\Models\Sede;
use App\Models\Venta;

class PedidoController extends Controller
{
    public function store(Request $request)
    {
        try {
            $request->validate([
                'idsede' => 'required|exists:sede,idsede',
                'nombre' => 'required|string|min:5|max:200',
                'dni' => 'required|digits:8',
                'horarecojo' => 'required|date_format:H:i',
                'items' => 'required|array|min:1',
                'items.*.idplato' => 'required|exists:platos,idplato',
                'items.*.cantidad' => 'required|integer|min:1|max:50',
            ], [
                'idsede.required' => 'Elige el local donde recogerás tu pedido.',
                'nombre.required' => 'Escribe tu nombre completo.',
                'nombre.min' => 'Escribe tu nombre completo.',
                'dni.required' => 'Escribe tu DNI.',
                'dni.digits' => 'El DNI debe tener 8 dígitos.',
                'horarecojo.required' => 'Elige la hora en que recogerás tu pedido.',
                'items.required' => 'Tu carrito está vacío.',
                'items.*.idplato.exists' => 'Uno de los productos ya no existe. Vacía el carrito y vuelve a pedir.',
            ]);
        } catch (\Illuminate\Validation\ValidationException $e) {
            return $this->error($e->validator->errors()->first());
        }

        if (!in_array($request->metodopago, ['Yape', 'Plin', 'Tarjeta'])) {
            return $this->error('Elige cómo pagar tu pedido: Yape, Plin o Tarjeta.');
        }

        $hora = $request->horarecojo;
        if ($hora < '12:00' || $hora > '22:30') {
            return $this->error('Entregamos pedidos de 12:00 a 22:30.');
        }
        if ($hora <= date('H:i')) {
            return $this->error('Esa hora ya pasó. Elige una hora de recojo más tarde.');
        }

        $total = 0;
        foreach ($request->items as $item) {
            $plato = Plato::find($item['idplato']);
            if ($plato->estadoplato != 1) {
                return $this->error('"' . $plato->nombreplato . '" está agotado. Quítalo del carrito para continuar.');
            }
            $total += $plato->precio * $item['cantidad'];
        }

        $venta = Venta::create([
            'fecha' => date('Y-m-d H:i:s'),
            'idsede' => $request->idsede,
            'tipo' => 'pedido_recojo',
            'cliente' => $request->nombre,
            'detalle' => 'Pedido web',
            'metodopago' => $request->metodopago,
            'monto' => $total,
        ]);

        $numero = 'BF-' . (10000 + $venta->idventa);
        $venta->update(['detalle' => 'Pedido ' . $numero . ' · recoge ' . $hora . ' · DNI ' . $request->dni]);

        return response()->json([
            'success' => true,
            'message' => 'Pedido ' . $numero . ' registrado.',
            'numero' => $numero,
            'total' => $total,
            'horarecojo' => $hora,
            'sede' => Sede::find($request->idsede)->nombre,
        ], 201);
    }

    private function error($mensaje, $codigo = 422)
    {
        return response()->json(['success' => false, 'message' => $mensaje], $codigo);
    }
}
