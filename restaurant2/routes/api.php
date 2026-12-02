<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\PlatoController;
use App\Http\Controllers\ClienteController;
use App\Http\Controllers\TrabajadorController;
use App\Http\Controllers\SedeController;
use App\Http\Controllers\TarifaController;
use App\Http\Controllers\MesaController;
use App\Http\Controllers\ReservaController;
use App\Http\Controllers\VentaController;
use App\Http\Controllers\ReporteController;
use App\Http\Controllers\PedidoController;
use App\Http\Controllers\ConfiguracionController;

// LOGIN
Route::post('/login', [AuthController::class, 'login']);
Route::post('/verificar-clave', [AuthController::class, 'verificarClave']);

// PLATOS
Route::get('/listarplatos', [PlatoController::class, 'index']);
Route::post('/platos', [PlatoController::class, 'store']);
Route::get('/platos/{id}', [PlatoController::class, 'show']);
Route::post('/platos/{id}', [PlatoController::class, 'update']);
Route::delete('/platos/{id}', [PlatoController::class, 'destroy']);

// CLIENTES
Route::get('/clientes', [ClienteController::class, 'index']);
Route::post('/clientes', [ClienteController::class, 'store']);
Route::get('/clientes/{id}', [ClienteController::class, 'show']);
Route::put('/clientes/{id}', [ClienteController::class, 'update']);
Route::delete('/clientes/{id}', [ClienteController::class, 'destroy']);

// TRABAJADORES
Route::get('/trabajadores', [TrabajadorController::class, 'index']);
Route::post('/trabajadores', [TrabajadorController::class, 'store']);
Route::get('/trabajadores/{id}', [TrabajadorController::class, 'show']);
Route::put('/trabajadores/{id}', [TrabajadorController::class, 'update']);
Route::delete('/trabajadores/{id}', [TrabajadorController::class, 'destroy']);

// SEDES Y TARIFAS
Route::get('/sedes', [SedeController::class, 'index']);
Route::get('/tarifas', [TarifaController::class, 'index']);
Route::put('/tarifas/{id}', [TarifaController::class, 'update']);

// MESAS
Route::get('/mesas', [MesaController::class, 'index']);
Route::post('/mesas', [MesaController::class, 'store']);
Route::put('/mesas/{id}', [MesaController::class, 'update']);
Route::delete('/mesas/{id}', [MesaController::class, 'destroy']);
Route::post('/mesas/{id}/bloquear', [MesaController::class, 'bloquear']);
Route::post('/mesas/{id}/desbloquear', [MesaController::class, 'desbloquear']);

// RESERVAS
Route::get('/listareservas', [ReservaController::class, 'index']);
Route::get('/reservas/monitor', [ReservaController::class, 'monitor']);
Route::get('/reservas/cliente/{idcliente}', [ReservaController::class, 'delCliente']);
Route::post('/reservas', [ReservaController::class, 'store']);
Route::put('/reservas/{id}/cancelar', [ReservaController::class, 'cancelar']);
Route::put('/reservas/{id}/llegada', [ReservaController::class, 'llegada']);

// VENTAS Y REPORTES
Route::get('/ventas', [VentaController::class, 'index']);
Route::post('/ventas', [VentaController::class, 'store']);
Route::get('/reportes', [ReporteController::class, 'index']);

// CONFIGURACIÓN
Route::get('/configuracion/reservas', [ConfiguracionController::class, 'estadoReservas']);
Route::put('/configuracion/reservas', [ConfiguracionController::class, 'cambiarReservas']);

// PEDIDOS PARA RECOGER
Route::post('/pedidos', [PedidoController::class, 'store']);

Route::get('/test', function () {
    return 'api funcionando';
});
