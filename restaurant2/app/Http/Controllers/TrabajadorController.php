<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use App\Models\Trabajador;

class TrabajadorController extends Controller
{
    private function mensajes()
    {
        return [
            'dni.required' => 'El DNI es obligatorio.',
            'dni.digits' => 'El DNI debe tener 8 dígitos.',
            'dni.unique' => 'Ese DNI ya está registrado.',
            'nombres.required' => 'El nombre es obligatorio.',
            'telefono.required' => 'El teléfono es obligatorio.',
            'telefono.digits' => 'El teléfono debe tener 9 dígitos.',
            'correo.required' => 'El correo es obligatorio.',
            'correo.email' => 'El correo no es válido.',
            'correo.unique' => 'Ese correo ya está registrado.',
            'usuario.required' => 'El usuario es obligatorio.',
            'usuario.alpha_dash' => 'El usuario solo puede tener letras, números, - y _ (sin espacios).',
            'usuario.unique' => 'Ese usuario ya está en uso.',
            'clave.required' => 'La contraseña es obligatoria.',
            'clave.min' => 'La contraseña debe tener al menos 6 caracteres.',
            'cargo.required' => 'El cargo es obligatorio.',
            'turno.required' => 'El turno es obligatorio.',
            'idsede.required_unless' => 'Elige la sede del trabajador.',
            'idsede.exists' => 'La sede elegida no existe.',
        ];
    }

    private function hayOtroAdmin($idtrabajador)
    {
        $otros = Trabajador::where('cargo', 'Administrador')
            ->where('estadotrabajador', 1)
            ->where('idtrabajador', '!=', $idtrabajador)
            ->count();

        return $otros > 0;
    }

    public function index()
    {
        $trabajadores = Trabajador::orderBy('nombres')->get();
        return response()->json($trabajadores, 200);
    }

    public function store(Request $request)
    {
        try {
            $request->validate([
                'dni' => 'required|digits:8|unique:trabajador,dni',
                'nombres' => 'required|string|max:200',
                'telefono' => 'required|digits:9',
                'correo' => 'required|email|max:120|unique:trabajador,correo',
                'usuario' => 'required|alpha_dash|max:50|unique:trabajador,usuario|unique:cliente,usuario_login',
                'clave' => 'required|string|min:6|max:50',
                'cargo' => 'required|string|max:80',
                'turno' => 'required|string|max:80',
                'idsede' => 'required_unless:cargo,Administrador|nullable|exists:sede,idsede',
                'estadotrabajador' => 'nullable|integer',
            ], $this->mensajes());

            $trabajador = Trabajador::create([
                'dni' => $request->dni,
                'nombres' => $request->nombres,
                'telefono' => $request->telefono,
                'correo' => $request->correo,
                'usuario' => $request->usuario,
                'clave' => Hash::make($request->clave),
                'cargo' => $request->cargo,
                'turno' => $request->turno,
                'idsede' => $request->idsede,
                'estadotrabajador' => $request->estadotrabajador ?? 1,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Trabajador registrado correctamente',
                'data' => $trabajador,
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
                'message' => 'Ocurrió un error al registrar el trabajador.',
                'error_detail' => $e->getMessage(),
            ], 500);
        }
    }

    public function show(string $id)
    {
        $trabajador = Trabajador::find($id);
        if (!$trabajador) {
            return response()->json(['message' => 'Trabajador no encontrado'], 404);
        }
        return response()->json($trabajador, 200);
    }

    public function update(Request $request, string $id)
    {
        try {
            $trabajador = Trabajador::find($id);
            if (!$trabajador) {
                return response()->json(['message' => 'Trabajador no encontrado'], 404);
            }

            $request->validate([
                'dni' => 'required|digits:8|unique:trabajador,dni,' . $id . ',idtrabajador',
                'nombres' => 'required|string|max:200',
                'telefono' => 'required|digits:9',
                'correo' => 'required|email|max:120|unique:trabajador,correo,' . $id . ',idtrabajador',
                'usuario' => 'required|alpha_dash|max:50|unique:trabajador,usuario,' . $id . ',idtrabajador|unique:cliente,usuario_login',
                'clave' => 'nullable|string|min:6|max:50',
                'cargo' => 'required|string|max:80',
                'turno' => 'required|string|max:80',
                'idsede' => 'required_unless:cargo,Administrador|nullable|exists:sede,idsede',
                'estadotrabajador' => 'nullable|integer',
            ], $this->mensajes());

            $nuevoEstado = $request->estadotrabajador ?? $trabajador->estadotrabajador;

            $dejaDeSerAdmin = $request->cargo != 'Administrador' || $nuevoEstado != 1;
            if ($trabajador->cargo == 'Administrador' && $dejaDeSerAdmin && !$this->hayOtroAdmin($trabajador->idtrabajador)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Debe quedar al menos un Administrador activo.',
                ], 422);
            }

            $datos = [
                'dni' => $request->dni,
                'nombres' => $request->nombres,
                'telefono' => $request->telefono,
                'correo' => $request->correo,
                'usuario' => $request->usuario,
                'cargo' => $request->cargo,
                'turno' => $request->turno,
                'idsede' => $request->idsede,
                'estadotrabajador' => $nuevoEstado,
            ];

            if ($request->clave) {
                $datos['clave'] = Hash::make($request->clave);
            }

            $trabajador->update($datos);

            return response()->json([
                'success' => true,
                'message' => 'Trabajador actualizado correctamente',
                'data' => $trabajador,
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
                'message' => 'Ocurrió un error al actualizar el trabajador.',
                'error_detail' => $e->getMessage(),
            ], 500);
        }
    }

    public function destroy(string $id)
    {
        $trabajador = Trabajador::find($id);
        if (!$trabajador) {
            return response()->json(['message' => 'Trabajador no encontrado'], 404);
        }

        if ($trabajador->cargo == 'Administrador' && !$this->hayOtroAdmin($trabajador->idtrabajador)) {
            return response()->json(['message' => 'No puedes eliminar al único Administrador activo.'], 422);
        }

        $trabajador->delete();
        return response()->json(['message' => 'Trabajador eliminado correctamente'], 200);
    }
}
