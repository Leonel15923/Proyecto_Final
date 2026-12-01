import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import { Offcanvas } from 'react-bootstrap';
import ModalPago from './ModalPago';
import { useCart } from '../context/CartContext';
import { useAuth } from '../context/AuthContext';
import { ROLES_REGISTRADOS } from '../data/usuarios';
import { soles } from '../utils/formato';
import { API_URL } from '../config';
import { error as alertaError } from '../utils/alertas';

const horasDeRecojo = () => {
  const ahora = new Date();
  let minutos = ahora.getHours() * 60 + ahora.getMinutes() + 30;
  minutos = Math.ceil(minutos / 30) * 30;
  if (minutos < 12 * 60) minutos = 12 * 60;

  const horas = [];
  for (let m = minutos; m <= 22 * 60 + 30; m += 30) {
    const hh = String(Math.floor(m / 60)).padStart(2, '0');
    const mm = String(m % 60).padStart(2, '0');
    horas.push(`${hh}:${mm}`);
  }
  return horas;
};

function CarritoOffcanvas() {
  const { items, total, cambiarCantidad, quitar, vaciar, sede, setSede, sedes, abierto, cerrar } = useCart();
  const { usuario } = useAuth();
  const registrado = usuario && ROLES_REGISTRADOS.includes(usuario.rol);
  const [confirmado, setConfirmado] = useState(null);
  const [horaRecojo, setHoraRecojo] = useState('');
  const [datosCliente, setDatosCliente] = useState(null);
  const [enviando, setEnviando] = useState(false);

  const horas = horasDeRecojo();
  const sedeActual = sedes.find((s) => s.codigo === sede) || sedes[0];

  const irAPagar = (e) => {
    e.preventDefault();
    setDatosCliente(
      registrado
        ? { nombre: usuario.nombre, dni: usuario.dni }
        : { nombre: e.target.nombre.value.trim(), dni: e.target.dni.value.trim() }
    );
  };

  const registrarPedido = async (metodopago) => {
    setEnviando(true);
    try {
      const res = await fetch(`${API_URL}/pedidos`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify({
          idsede: sedeActual.idsede,
          nombre: datosCliente.nombre,
          dni: datosCliente.dni,
          horarecojo: horaRecojo,
          metodopago,
          items: items.map((item) => ({ idplato: item.id, cantidad: item.cantidad })),
        }),
      });
      const data = await res.json();

      if (!res.ok) {
        setDatosCliente(null);
        alertaError('No se pudo confirmar el pedido', data.message);
        return;
      }

      setConfirmado({ ...data, ...datosCliente, metodopago });
      setDatosCliente(null);
      setHoraRecojo('');
      vaciar();
    } catch (err) {
      setDatosCliente(null);
      alertaError('Sin conexión', 'No se pudo conectar con el servidor. Inténtalo de nuevo.');
    } finally {
      setEnviando(false);
    }
  };

  return (
    <Offcanvas show={abierto} onHide={cerrar} onExited={() => setConfirmado(null)} placement="end">
      <Offcanvas.Header closeButton className="border-bottom">
        <Offcanvas.Title className="fw-bold">🛒 Tu pedido</Offcanvas.Title>
      </Offcanvas.Header>

      <Offcanvas.Body className="d-flex flex-column">
        {confirmado ? (
          <div className="text-center my-auto">
            <div className="display-4 mb-2">🎉</div>
            <h5 className="fw-bold">¡Pedido confirmado!</h5>
            <p className="text-muted mb-1">Código para recoger</p>
            <p className="fs-3 fw-bold text-brand mb-1">{confirmado.numero}</p>
            <p className="text-muted mb-1">A nombre de <strong>{confirmado.nombre}</strong> · DNI {confirmado.dni}</p>
            <p className="text-muted mb-1">{confirmado.sede} · Pagado {soles(confirmado.total)} con {confirmado.metodopago}</p>
            <p className="fw-semibold mb-3">Recógelo hoy a las {confirmado.horarecojo} hrs</p>
            <p className="small text-muted">Muestra este código y tu DNI en caja.</p>
            <button type="button" className="btn btn-brand px-4" onClick={cerrar}>Seguir navegando</button>
          </div>
        ) : items.length === 0 ? (
          <div className="text-center my-auto">
            <div className="display-4 mb-2">🛒</div>
            <p className="text-muted">Tu carrito está vacío.</p>
            <Link to="/carta" className="btn btn-brand px-4" onClick={cerrar}>Ver Carta Web</Link>
          </div>
        ) : (
          <form className="d-flex flex-column flex-grow-1" onSubmit={irAPagar}>
            <ul className="list-unstyled mb-3">
              {items.map((item) => (
                <li key={item.id} className="d-flex align-items-center gap-2 py-2 border-bottom">
                  <div className="flex-grow-1">
                    <div className="fw-semibold small">{item.nombre}</div>
                    <div className="text-muted small">{soles(item.precio)} c/u</div>
                  </div>
                  <button type="button" className="btn btn-outline-secondary btn-cantidad" onClick={() => cambiarCantidad(item.id, -1)}>−</button>
                  <span className="fw-semibold px-1">{item.cantidad}</span>
                  <button type="button" className="btn btn-outline-secondary btn-cantidad" onClick={() => cambiarCantidad(item.id, 1)}>+</button>
                  <div className="fw-bold small text-end" style={{ minWidth: 72 }}>{soles(item.precio * item.cantidad)}</div>
                  <button type="button" className="btn btn-link text-danger p-0 ms-1" onClick={() => quitar(item.id)}>✕</button>
                </li>
              ))}
            </ul>

            <label htmlFor="sede-carrito" className="form-label small fw-bold mb-1">📍 Pedir para / local</label>
            <select id="sede-carrito" className="form-select form-select-sm mb-2" value={sedeActual?.codigo || ''} onChange={(e) => setSede(e.target.value)}>
              {sedes.map((s) => <option key={s.idsede} value={s.codigo}>{s.nombre}</option>)}
            </select>

            <label htmlFor="hora-carrito" className="form-label small fw-bold mb-1">🕒 Hora de recojo (hoy)</label>
            {horas.length > 0 ? (
              <select id="hora-carrito" className="form-select form-select-sm mb-3" value={horaRecojo}
                onChange={(e) => setHoraRecojo(e.target.value)} required>
                <option value="">Elegir hora</option>
                {horas.map((h) => <option key={h} value={h}>{h} hrs</option>)}
              </select>
            ) : (
              <p className="small text-danger mb-3">Por hoy ya no recibimos pedidos (entregamos hasta las 22:30).</p>
            )}

            {registrado ? (
              <div className="bg-brasa-gris rounded-3 p-2 small mb-3">
                Pedido a nombre de <strong>{usuario.nombre}</strong> · DNI {usuario.dni}
              </div>
            ) : (
              <div className="form-brasa mb-3">
                <p className="small fw-bold mb-2">Datos para tu pedido</p>
                <input name="nombre" className="form-control form-control-sm mb-2" placeholder="Nombre completo *" required minLength={5} />
                <input name="dni" className="form-control form-control-sm" placeholder="DNI (8 dígitos) *" required pattern="\d{8}" title="8 dígitos" maxLength={8} />
              </div>
            )}

            <div className="mt-auto">
              <div className="d-flex justify-content-between align-items-center mb-3">
                <span className="fw-semibold">Total</span>
                <span className="precio fs-4">{soles(total)}</span>
              </div>
              {!registrado && (
                <p className="small text-muted">¿Tienes cuenta? <Link to="/login" onClick={cerrar} className="text-brand">Inicia sesión</Link> y usaremos tus datos.</p>
              )}
              <button type="submit" className="btn btn-brand w-100 fw-semibold mb-2" disabled={horas.length === 0 || !sedeActual}>
                Ir a pagar {soles(total)}
              </button>
              <p className="small text-muted text-center mb-2">El pedido se paga por adelantado (Yape, Plin o tarjeta).</p>
              <button type="button" className="btn btn-outline-secondary w-100 btn-sm" onClick={vaciar}>Vaciar carrito</button>
            </div>
          </form>
        )}
      </Offcanvas.Body>

      <ModalPago
        show={datosCliente !== null}
        total={total}
        detalle={`${sedeActual?.nombre || ''} · Recojo ${horaRecojo} hrs`}
        procesando={enviando}
        alConfirmar={registrarPedido}
        alCerrar={() => setDatosCliente(null)}
      />
    </Offcanvas>
  );
}

export default CarritoOffcanvas;
