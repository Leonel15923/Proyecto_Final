<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use App\Models\Cliente;

class ClienteController extends Controller
{
    private function mensajes()
    {
        return [
            'dni.required' => 'El DNI es obligatorio.',
            'dni.digits' => 'El DNI debe tener 8 dígitos.',
            'dni.unique' => 'Ese DNI ya está registrado.',
            'nombres.required' => 'El nombre es obligatorio.',
            'usuario_login.required' => 'El usuario es obligatorio.',
            'usuario_login.alpha_dash' => 'El usuario solo puede tener letras, números, - y _ (sin espacios).',
            'usuario_login.unique' => 'Ese usuario ya está en uso.',
            'telefono.required' => 'El teléfono es obligatorio.',
            'telefono.digits' => 'El teléfono debe tener 9 dígitos.',
            'telefono.unique' => 'Ese teléfono ya está registrado.',
            'correo.required' => 'El correo es obligatorio.',
            'correo.email' => 'El correo no es válido.',
            'correo.unique' => 'Ese correo ya está registrado.',
            'clave.required' => 'La contraseña es obligatoria.',
            'clave.min' => 'La contraseña debe tener al menos 6 caracteres.',
        ];
    }

    public function index()
    {
        $clientes = Cliente::all();
        return response()->json($clientes, 200);
    }

    public function store(Request $request)
    {
        try {
            $request->merge(['usuario_login' => ltrim(trim($request->usuario_login ?? ''), '@')]);

            $request->validate([
                'dni' => 'required|digits:8|unique:cliente,dni',
                'nombres' => 'required|string|max:200',
                'usuario_login' => 'required|alpha_dash|max:50|unique:cliente,usuario_login|unique:trabajador,usuario',
                'telefono' => 'required|digits:9|unique:cliente,telefono',
                'correo' => 'required|email|max:100|unique:cliente,correo',
                'direccion' => 'nullable|string|max:200',
                'clave' => 'required|string|min:6|max:50',
                'usuario' => 'nullable|exists:trabajador,idtrabajador',
                'estadocliente' => 'nullable|integer',
            ], $this->mensajes());

            $cliente = Cliente::create([
                'dni' => $request->dni,
                'nombres' => $request->nombres,
                'usuario_login' => $request->usuario_login,
                'telefono' => $request->telefono,
                'correo' => $request->correo,
                'direccion' => $request->direccion ?: 'Sin datos',
                'clave' => Hash::make($request->clave),
                'fechasistema' => date('Y-m-d'),
                'usuario' => $request->usuario,
                'estadocliente' => $request->estadocliente ?? 1,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Cliente registrado correctamente',
                'data' => $cliente,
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
                'message' => 'Ocurrió un error al registrar el cliente.',
                'error_detail' => $e->getMessage(),
            ], 500);
        }
    }

    public function show(string $id)
    {
        $cliente = Cliente::find($id);
        if (!$cliente) {
            return response()->json(['message' => 'Cliente no encontrado'], 404);
        }
        return response()->json($cliente, 200);
    }

    public function update(Request $request, string $id)
    {
        try {
            $cliente = Cliente::find($id);
            if (!$cliente) {
                return response()->json(['message' => 'Cliente no encontrado'], 404);
            }

            $request->merge(['usuario_login' => ltrim(trim($request->usuario_login ?? ''), '@')]);

            $request->validate([
                'dni' => 'required|digits:8|unique:cliente,dni,' . $id . ',idcliente',
                'nombres' => 'required|string|max:200',
                'usuario_login' => 'required|alpha_dash|max:50|unique:cliente,usuario_login,' . $id . ',idcliente|unique:trabajador,usuario',
                'telefono' => 'required|digits:9|unique:cliente,telefono,' . $id . ',idcliente',
                'correo' => 'required|email|max:100|unique:cliente,correo,' . $id . ',idcliente',
                'direccion' => 'nullable|string|max:200',
                'clave' => 'nullable|string|min:6|max:50',
                'estadocliente' => 'nullable|integer',
            ], $this->mensajes());

            $datos = [
                'dni' => $request->dni,
                'nombres' => $request->nombres,
                'usuario_login' => $request->usuario_login,
                'telefono' => $request->telefono,
                'correo' => $request->correo,
                'direccion' => $request->direccion ?: 'Sin datos',
                'estadocliente' => $request->estadocliente ?? $cliente->estadocliente,
            ];

            if ($request->clave) {
                $datos['clave'] = Hash::make($request->clave);
            }

            $cliente->update($datos);

            return response()->json([
                'success' => true,
                'message' => 'Cliente actualizado correctamente',
                'data' => $cliente->fresh(),
            ], 200);
        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'errors' => $e->errors(),
                'message' => $e->validator->errors()->first(),
            ], 422);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Ocurrió un error al actualizar el cliente.',
                'error_detail' => $e->getMessage(),
            ], 500);
        }
    }

    public function destroy(string $id)
    {
        $cliente = Cliente::find($id);
        if (!$cliente) {
            return response()->json(['message' => 'Cliente no encontrado'], 404);
        }

        $cliente->delete();
        return response()->json(['message' => 'Cliente eliminado correctamente'], 200);
    }
}
