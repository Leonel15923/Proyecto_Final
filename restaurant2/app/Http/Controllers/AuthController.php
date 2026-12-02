<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use App\Models\Trabajador;
use App\Models\Cliente;

class AuthController extends Controller
{
    public function login(Request $request)
    {
        $usuario = trim($request->usuario ?? '');
        $clave = $request->clave ?? '';

        if ($usuario == '' || $clave == '') {
            return response()->json(['success' => false, 'message' => 'Ingresa tu usuario y contraseña.'], 422);
        }

        $trabajador = Trabajador::where('usuario', $usuario)->orWhere('correo', $usuario)->first();

        if ($trabajador && $this->claveCorrecta($clave, $trabajador->clave)) {
            if ($trabajador->estadotrabajador != 1) {
                return response()->json(['success' => false, 'message' => 'Tu cuenta de trabajador está inactiva. Comunícate con el administrador.'], 403);
            }

            if ($trabajador->cargo == 'Administrador') {
                $rol = 'admin';
            } elseif ($trabajador->cargo == 'Recepción') {
                $rol = 'recepcionista';
            } else {
                return response()->json(['success' => false, 'message' => 'Tu cargo no tiene acceso al sistema web.'], 403);
            }

            return response()->json([
                'success' => true,
                'usuario' => [
                    'id' => $trabajador->idtrabajador,
                    'nombre' => $trabajador->nombres,
                    'usuario' => $trabajador->usuario,
                    'dni' => $trabajador->dni,
                    'telefono' => $trabajador->telefono,
                    'correo' => $trabajador->correo,
                    'idsede' => $trabajador->idsede,
                    'rol' => $rol,
                ],
            ], 200);
        }

        $login = ltrim($usuario, '@');
        $cliente = Cliente::where('usuario_login', $login)->orWhere('correo', $usuario)->first();

        if ($cliente && $this->claveCorrecta($clave, $cliente->clave)) {
            if ($cliente->estadocliente != 1) {
                return response()->json([
                    'success' => false,
                    'message' => 'Tu cuenta está desactivada. Acércate a uno de nuestros locales para solicitar la reactivación.',
                ], 403);
            }

            return response()->json([
                'success' => true,
                'usuario' => [
                    'id' => $cliente->idcliente,
                    'nombre' => $cliente->nombres,
                    'usuario' => $cliente->usuario_login,
                    'dni' => $cliente->dni,
                    'telefono' => $cliente->telefono,
                    'correo' => $cliente->correo,
                    'rol' => 'cliente',
                ],
            ], 200);
        }

        return response()->json(['success' => false, 'message' => 'Usuario o contraseña incorrectos.'], 401);
    }

    public function verificarClave(Request $request)
    {
        $trabajador = Trabajador::find($request->idtrabajador);

        if (!$trabajador || !$this->claveCorrecta($request->clave ?? '', $trabajador->clave)) {
            return response()->json(['success' => false, 'message' => 'Contraseña incorrecta.'], 401);
        }

        return response()->json(['success' => true], 200);
    }

    private function claveCorrecta($clave, $claveEncriptada)
    {
        try {
            return Hash::check($clave, $claveEncriptada);
        } catch (\Exception $e) {
            return false;
        }
    }
}
