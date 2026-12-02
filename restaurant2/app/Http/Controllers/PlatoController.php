<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Plato;

class PlatoController extends Controller
{
    private $imagenPorDefecto = 'pollo_entero.png';

    private function mensajes()
    {
        return [
            'nombreplato.required' => 'El nombre del producto es obligatorio.',
            'nombreplato.unique' => 'Ya existe un producto con ese nombre.',
            'categoria.required' => 'La categoría es obligatoria.',
            'precio.required' => 'El precio es obligatorio.',
            'precio.numeric' => 'El precio debe ser un número.',
            'imagen.image' => 'El archivo debe ser una imagen.',
            'imagen.mimes' => 'La imagen debe ser .png, .jpg o .jpeg.',
            'imagen.max' => 'La imagen no puede pesar más de 4 MB.',
        ];
    }

    private function guardarImagen($archivo)
    {
        $nombre = $archivo->getClientOriginalName();

        if (!preg_match('/^[A-Za-z0-9_\-]+\.(png|jpg|jpeg)$/i', $nombre)) {
            return 'El nombre del archivo solo puede tener letras, números, - y _ (sin espacios ni tildes).';
        }

        if (file_exists(public_path('img/' . $nombre))) {
            return 'Ya existe una imagen llamada "' . $nombre . '". Cambia el nombre del archivo y vuelve a subirlo.';
        }

        $archivo->move(public_path('img'), $nombre);
        return null;
    }

    private function borrarImagenSiNoSeUsa($nombre)
    {
        if (!$nombre || $nombre == $this->imagenPorDefecto) {
            return;
        }

        $enUso = Plato::where('imagen', $nombre)->count();
        if ($enUso == 0 && file_exists(public_path('img/' . $nombre))) {
            unlink(public_path('img/' . $nombre));
        }
    }

    public function index()
    {
        $objplato = Plato::all();
        return response()->json($objplato, 200);
    }

    public function store(Request $request)
    {
        try {
            $request->validate([
                'nombreplato' => 'required|string|max:100|unique:platos,nombreplato',
                'descripcion' => 'nullable|string|max:255',
                'categoria' => 'required|string|max:100',
                'precio' => 'required|numeric|min:0',
                'precio_anterior' => 'nullable|numeric|min:0',
                'imagen' => 'nullable|image|mimes:png,jpg,jpeg|max:4096',
                'estadoplato' => 'nullable|integer',
            ], $this->mensajes());

            $nombreImagen = $this->imagenPorDefecto;

            if ($request->hasFile('imagen')) {
                $error = $this->guardarImagen($request->file('imagen'));
                if ($error) {
                    return response()->json(['success' => false, 'message' => $error], 422);
                }
                $nombreImagen = $request->file('imagen')->getClientOriginalName();
            }

            $objplato = Plato::create([
                'nombreplato' => $request->nombreplato,
                'descripcion' => $request->descripcion,
                'categoria' => $request->categoria,
                'precio' => $request->precio,
                'precio_anterior' => $request->precio_anterior,
                'imagen' => $nombreImagen,
                'estadoplato' => $request->estadoplato ?? 1,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Plato registrado correctamente',
                'data' => $objplato,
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
                'message' => 'Ocurrió un error al registrar el plato.',
                'error_detail' => $e->getMessage(),
            ], 500);
        }
    }

    public function show($id)
    {
        $plato = Plato::find($id);
        if (!$plato) {
            return response()->json(['message' => 'Plato no encontrado'], 404);
        }
        return response()->json($plato, 200);
    }

    public function update(Request $request, $id)
    {
        try {
            $plato = Plato::find($id);
            if (!$plato) {
                return response()->json(['message' => 'Plato no encontrado'], 404);
            }

            $request->validate([
                'nombreplato' => 'required|string|max:100|unique:platos,nombreplato,' . $id . ',idplato',
                'descripcion' => 'nullable|string|max:255',
                'categoria' => 'required|string|max:100',
                'precio' => 'required|numeric|min:0',
                'precio_anterior' => 'nullable|numeric|min:0',
                'imagen' => 'nullable|image|mimes:png,jpg,jpeg|max:4096',
                'estadoplato' => 'nullable|integer',
            ], $this->mensajes());

            $imagenAnterior = $plato->imagen;
            $nombreImagen = $imagenAnterior;

            if ($request->hasFile('imagen')) {
                $error = $this->guardarImagen($request->file('imagen'));
                if ($error) {
                    return response()->json(['success' => false, 'message' => $error], 422);
                }
                $nombreImagen = $request->file('imagen')->getClientOriginalName();
            }

            $plato->update([
                'nombreplato' => $request->nombreplato,
                'descripcion' => $request->descripcion,
                'categoria' => $request->categoria,
                'precio' => $request->precio,
                'precio_anterior' => $request->precio_anterior,
                'imagen' => $nombreImagen,
                'estadoplato' => $request->estadoplato ?? $plato->estadoplato,
            ]);

            if ($nombreImagen != $imagenAnterior) {
                $this->borrarImagenSiNoSeUsa($imagenAnterior);
            }

            return response()->json([
                'success' => true,
                'message' => 'Plato actualizado correctamente',
                'data' => $plato,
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
                'message' => 'Ocurrió un error al actualizar el plato.',
                'error_detail' => $e->getMessage(),
            ], 500);
        }
    }

    public function destroy(string $id)
    {
        $plato = Plato::find($id);
        if (!$plato) {
            return response()->json(['message' => 'Plato no encontrado'], 404);
        }

        $imagen = $plato->imagen;
        $plato->delete();
        $this->borrarImagenSiNoSeUsa($imagen);

        return response()->json(['message' => 'Plato eliminado correctamente'], 200);
    }
}
