import React, { useEffect, useState } from 'react';
import { useOutletContext } from 'react-router-dom';
import { Alert, Modal } from 'react-bootstrap';
import { useAuth } from '../../context/AuthContext';
import ModalContrasena from './ModalContrasena';
import { API_URL } from '../../config';
import { fechaISO, fechaCorta, hora as horaCorta, soles } from '../../utils/formato';
import { HORAS, METODOS_TELEFONO, opcionesPersonas } from '../../utils/reservas';
import { confirmar, exito, error as alertaError } from '../../utils/alertas';

const badgesMesa = {
  habilitada: ['badge-abierto', 'Habilitada'],
  reservada: ['badge-naranja', 'Reservada'],
  bloqueada: ['badge-gris', 'Bloqueada'],
  mantenimiento: ['badge-azul', 'Mantenimiento'],
};
const badgesReserva = {
  confirmada: ['badge-azul', 'Confirmada'],
  asistio: ['badge-abierto', 'En Comedor'],
  no_asistio: ['badge-cerrado', 'No se presentó'],
};

const enviar = async (ruta, metodo, datos) => {
  const res = await fetch(`${API_URL}${ruta}`, {
    method: metodo,
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: datos ? JSON.stringify(datos) : undefined,
  });
  const data = await res.json();
  return { ok: res.ok, data };
};

function ReservasMesas() {
  const avisar = useOutletContext();
  const { usuario } = useAuth();
  const esAdmin = usuario.rol === 'admin';
  const hoy = fechaISO();

  const [sedes, setSedes] = useState([]);
  const [tarifas, setTarifas] = useState([]);
  const [idsede, setIdsede] = useState(usuario.idsede || '');
  const [fecha, setFecha] = useState(hoy);
  const [mesas, setMesas] = useState([]);
  const [monitor, setMonitor] = useState([]);

  const [reservando, setReservando] = useState(null);
  const [cancelando, setCancelando] = useState(null);
  const [guardando, setGuardando] = useState(false);

  const [cerradas, setCerradas] = useState(false);
  const [pidiendoCierre, setPidiendoCierre] = useState(false);
  const [nuevaMesa, setNuevaMesa] = useState(false);
  const [configurando, setConfigurando] = useState(false);
  const [mesasConfig, setMesasConfig] = useState([]);
  const [mesaConfig, setMesaConfig] = useState(null);
  const [avisoConfig, setAvisoConfig] = useState(null);

  const esPasado = fecha < hoy;
  const nombreSede = sedes.find((s) => s.idsede === Number(idsede))?.nombre || '';

  // ---------- Cargar datos ----------
  useEffect(() => {
    const cargarDatos = async () => {
      try {
        const resSedes = await fetch(`${API_URL}/sedes`);
        const lista = await resSedes.json();
        setSedes(lista);
        if (!usuario.idsede && lista.length > 0) setIdsede(lista[0].idsede);

        const resTarifas = await fetch(`${API_URL}/tarifas`);
        setTarifas(await resTarifas.json());

        const resEstado = await fetch(`${API_URL}/configuracion/reservas`);
        const estado = await resEstado.json();
        setCerradas(!estado.abiertas);
      } catch (err) {
        alertaError('Sin conexión', 'No se pudo conectar con Laravel. Revisa que Apache y MySQL estén encendidos.');
      }
    };
    cargarDatos();
  }, []);

  const cargarMesas = async () => {
    if (!idsede) return;
    try {
      const res = await fetch(`${API_URL}/mesas?idsede=${idsede}&fecha=${fecha}&panel=1`);
      setMesas(await res.json());
    } catch (err) {
      setMesas([]);
    }
  };

  const cargarMonitor = async () => {
    if (!idsede) return;
    try {
      const res = await fetch(`${API_URL}/reservas/monitor?idsede=${idsede}`);
      setMonitor(await res.json());
    } catch (err) {
      setMonitor([]);
    }
  };

  const recargar = () => {
    cargarMesas();
    cargarMonitor();
  };

  useEffect(() => {
    cargarMesas();
  }, [idsede, fecha]);

  useEffect(() => {
    cargarMonitor();
  }, [idsede]);

  const bloquear = async (m) => {
    const ok = await confirmar(`¿Bloquear la Mesa #${m.numero}?`, `Solo el ${fechaCorta(fecha)}. Los clientes la verán en gris ese día.`, 'Sí, bloquear');
    if (!ok) return;
    const { ok: listo, data } = await enviar(`/mesas/${m.idmesa}/bloquear`, 'POST', { fecha, idtrabajador: usuario.id });
    if (listo) avisar(data.message);
    else alertaError('No se pudo bloquear', data.message);
    cargarMesas();
  };

  const desbloquear = async (m) => {
    const { ok, data } = await enviar(`/mesas/${m.idmesa}/desbloquear`, 'POST', { fecha });
    if (ok) avisar(`Mesa #${m.numero} desbloqueada.`);
    else alertaError('No se pudo desbloquear', data.message);
    cargarMesas();
  };

  const confirmarReserva = async (e) => {
    e.preventDefault();
    const form = e.target;
    setGuardando(true);
    try {
      const { ok, data } = await enviar('/reservas', 'POST', {
        canal: 'telefono',
        idtrabajador: usuario.id,
        nombrecliente: form.nombre.value.trim(),
        dnicliente: form.dni.value.trim(),
        idmesa: reservando.idmesa,
        fechareserva: fecha,
        horareserva: form.hora.value,
        cantidadpersonas: Number(form.personas.value),
        metodopago: form.metodo.value,
      });

      if (!ok) {
        alertaError('No se pudo reservar', data.message);
        return;
      }
      setReservando(null);
      exito(
        '¡Reserva confirmada!',
        `${data.data.codigo} · Mesa #${reservando.numero} · ${fechaCorta(fecha)} ${horaCorta(data.data.horareserva)} hrs · Adelanto ${soles(data.data.montoadelanto)}`
      );
      recargar();
    } catch (err) {
      alertaError('Sin conexión', 'No se pudo conectar con Laravel.');
    } finally {
      setGuardando(false);
    }
  };

  const cancelarReserva = async () => {
    const { ok, data } = await enviar(`/reservas/${cancelando.idreserva}/cancelar`, 'PUT', { idtrabajador: usuario.id });
    setCancelando(null);
    if (ok) avisar(data.message);
    else alertaError('No se pudo cancelar', data.message);
    recargar();
  };

  const registrarLlegada = async (r) => {
    const ok = await confirmar(
      `¿Registrar la llegada de ${r.nombrecliente}?`,
      `Reserva ${r.codigo}. Se aplicará el abono de ${soles(r.montoadelanto)} a su consumo.`,
      'Sí, registrar'
    );
    if (!ok) return;
    const { ok: listo, data } = await enviar(`/reservas/${r.idreserva}/llegada`, 'PUT', { idtrabajador: usuario.id });
    if (listo) avisar(data.message);
    else alertaError('No se pudo registrar', data.message);
    recargar();
  };

  // Abrir / cerrar reservas web
  const cambiarCierre = async () => {
    setPidiendoCierre(false);
    const { ok, data } = await enviar('/configuracion/reservas', 'PUT', { abiertas: cerradas });
    if (ok) {
      setCerradas(!data.abiertas);
      avisar(data.message);
    } else {
      alertaError('No se pudo cambiar', data.message);
    }
  };

  const cargarConfiguracion = async () => {
    const res = await fetch(`${API_URL}/mesas?idsede=${idsede}`);
    setMesasConfig(await res.json());
  };

  const abrirConfiguracion = () => {
    setAvisoConfig(null);
    setMesaConfig(null);
    setConfigurando(true);
    cargarConfiguracion();
  };

  const resultadoConfig = (ok, data) => {
    setAvisoConfig({ variante: ok ? 'success' : 'danger', texto: data.message });
    setMesaConfig(null);
    cargarConfiguracion();
    cargarMesas();
  };

  const cambiarTipo = async (m) => {
    const otroTipo = m.tipo === 'normal' ? 'familiar' : 'normal';
    const { ok, data } = await enviar(`/mesas/${m.idmesa}`, 'PUT', { tipo: otroTipo });
    resultadoConfig(ok, data);
  };

  const cambiarMantenimiento = async (m) => {
    const nuevo = m.estadomesa === 'mantenimiento' ? 'activa' : 'mantenimiento';
    const { ok, data } = await enviar(`/mesas/${m.idmesa}`, 'PUT', { estadomesa: nuevo });
    resultadoConfig(ok, data);
  };

  const eliminarMesa = async (m) => {
    const ok = await confirmar(`¿Eliminar la Mesa #${m.numero}?`, 'Se quitará de la sede permanentemente.', 'Sí, eliminar');
    if (!ok) return;
    const { ok: listo, data } = await enviar(`/mesas/${m.idmesa}`, 'DELETE');
    resultadoConfig(listo, data);
  };

  const registrarMesa = async (e) => {
    e.preventDefault();
    const { ok, data } = await enviar('/mesas', 'POST', { idsede, tipo: e.target.tipo.value });
    if (ok) {
      avisar(`${data.message} (${nombreSede})`);
      setNuevaMesa(false);
      cargarMesas();
    } else {
      alertaError('No se pudo registrar', data.message);
    }
  };

  const siguienteNumero = mesas.length > 0 ? Math.max(...mesas.map((m) => m.numero)) + 1 : 1;

  return (
    <>
      <div className="d-flex flex-wrap align-items-center gap-3 mb-1">
        <h1 className="h3 fw-bold mb-0">Gestión de Reservas y Mesas</h1>
        {esAdmin ? (
          <select className="form-select fw-semibold w-auto" aria-label="Sede" value={idsede} onChange={(e) => setIdsede(e.target.value)}>
            {sedes.map((s) => <option key={s.idsede} value={s.idsede}>Sede: {s.nombre}</option>)}
          </select>
        ) : (
          <span className="badge rounded-pill badge-gris px-3 py-2">{nombreSede}</span>
        )}
      </div>
      <p className="text-muted small mb-4">
        {esAdmin
          ? 'Capacidad del salón, reservas por teléfono, bloqueos y control de llegada en vivo.'
          : 'Control de disponibilidad del salón y validación de llegada de clientes.'}
      </p>

      {cerradas && (
        <Alert variant="danger" className="small fw-semibold">
          Las reservas web están cerradas momentáneamente. Las reservas ya registradas se mantienen.
        </Alert>
      )}

      {esAdmin && (
        <>
          <div className="row g-3 mb-3">
            <div className="col-md-4">
              <div className="card-brasa p-3">
                <p className="small text-muted fw-semibold mb-1">TOTAL MESAS</p>
                <p className="fs-3 fw-bold mb-0">{mesas.length} Mesas</p>
              </div>
            </div>
            <div className="col-md-4">
              <div className="card-brasa p-3">
                <p className="small text-muted fw-semibold mb-1">RESERVAS HOY</p>
                <p className="fs-3 fw-bold text-brand mb-0">{monitor.length} Reservas</p>
              </div>
            </div>
            <div className="col-md-4">
              <div className="card-brasa p-3">
                <p className="small text-muted fw-semibold mb-1">EN MANTENIMIENTO</p>
                <p className="fs-3 fw-bold text-secondary mb-0">
                  {mesas.filter((m) => m.estado === 'mantenimiento').length} Mesa(s)
                </p>
              </div>
            </div>
          </div>
          <div className="d-flex justify-content-end gap-2 mb-3">
            <button type="button" className="btn btn-brand btn-sm fw-semibold px-4" onClick={() => setNuevaMesa(true)}>+ Nueva Mesa</button>
            <button type="button" className="btn btn-brand btn-sm fw-semibold px-4" onClick={abrirConfiguracion}>Configurar mesas</button>
          </div>
        </>
      )}

      <section className="card-brasa p-3 p-md-4 mb-4">
        <div className="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-3">
          <div>
            <h2 className="h5 fw-bold mb-1">Estado de Mesas</h2>
            <p className="small text-muted mb-0">Disponibilidad de cada mesa en el día elegido. Puedes reservar por teléfono, bloquear o cancelar.</p>
          </div>
          <div>
            <label htmlFor="fecha-mesas" className="small text-muted fw-semibold d-block">Día</label>
            <input id="fecha-mesas" type="date" className="form-control fw-semibold" value={fecha}
              onChange={(e) => setFecha(e.target.value || hoy)} />
          </div>
        </div>

        {esPasado && <p className="small text-muted">📖 Día pasado: solo lectura.</p>}

        <div className="table-responsive">
          <table className="table tabla-panel align-middle mb-0">
            <thead>
              <tr>
                <th>N° Mesa</th>
                <th>Tipo / Capacidad</th>
                <th>Estado</th>
                <th>Reserva</th>
                <th className="text-center">Acciones</th>
              </tr>
            </thead>
            <tbody>
              {mesas.length === 0 && (
                <tr><td colSpan="5" className="text-center text-muted py-4">No hay mesas en esta sede.</td></tr>
              )}
              {mesas.map((m) => (
                <tr key={m.idmesa}>
                  <td className="fw-bold">Mesa #{m.numero}</td>
                  <td className="text-muted text-capitalize">{m.tipo} · hasta {m.capacidad} pers.</td>
                  <td>
                    <span className={`badge rounded-pill px-3 py-2 ${badgesMesa[m.estado][0]}`}>{badgesMesa[m.estado][1]}</span>
                  </td>
                  <td className="small">
                    {m.codigo ? (
                      <>
                        <strong>{m.codigo}</strong> · {m.nombrecliente}
                        <span className="text-muted d-block">{horaCorta(m.horareserva)} hrs</span>
                      </>
                    ) : (
                      <span className="text-muted">—</span>
                    )}
                  </td>
                  <td className="text-center small fw-semibold">
                    {esPasado ? (
                      <span className="text-muted">—</span>
                    ) : (
                      <>
                        {m.estado === 'habilitada' && (
                          <>
                            <button type="button" className="btn btn-link btn-sm p-0 fw-semibold" onClick={() => setReservando(m)}>Reservar</button>
                            <span className="text-primary mx-1">|</span>
                            <button type="button" className="btn btn-link btn-sm p-0 fw-semibold" onClick={() => bloquear(m)}>Bloquear</button>
                          </>
                        )}
                        {m.estado === 'reservada' && (
                          <button type="button" className="btn btn-link btn-sm p-0 fw-semibold text-danger" onClick={() => setCancelando(m)}>
                            Cancelar reserva
                          </button>
                        )}
                        {m.estado === 'bloqueada' && (
                          <button type="button" className="btn btn-link btn-sm p-0 fw-semibold" onClick={() => desbloquear(m)}>Desbloquear</button>
                        )}
                        {m.estado === 'mantenimiento' && <span className="text-muted">En mantenimiento</span>}
                      </>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="card-brasa p-3 p-md-4">
        <div className="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-3">
          <div>
            <h2 className="h5 fw-bold mb-1">Monitor de Reservas del Día (Caja y Asistencia)</h2>
            <p className="small text-muted mb-0">
              Hoy, {fechaCorta(hoy)}. Registra la llegada de cada cliente. Pasados 15 minutos sin llegar, la mesa se libera sola.
            </p>
          </div>
          <button type="button" className="btn btn-light border btn-sm fw-semibold" onClick={recargar}>↻ Actualizar</button>
        </div>

        <div className="table-responsive">
          <table className="table tabla-panel align-middle mb-0">
            <thead>
              <tr>
                <th>Cód. reserva</th>
                <th>Cliente</th>
                <th>Mesa / Personas</th>
                <th>Hora</th>
                <th>Adelanto</th>
                <th>Estado</th>
                <th>Acciones caja</th>
              </tr>
            </thead>
            <tbody>
              {monitor.length === 0 && (
                <tr><td colSpan="7" className="text-center text-muted py-4">No hay reservas para hoy en esta sede.</td></tr>
              )}
              {monitor.map((r) => (
                <tr key={r.idreserva}>
                  <td className="fw-bold">{r.codigo}</td>
                  <td>
                    <span className="fw-bold">{r.nombrecliente}</span>
                    {r.canal === 'telefono' && <span className="text-muted small d-block">📞 por teléfono</span>}
                  </td>
                  <td className="text-muted">Mesa #{r.mesa} ({r.cantidadpersonas} pers.)</td>
                  <td className="text-muted text-nowrap">{horaCorta(r.horareserva)} hrs</td>
                  <td className={`fw-bold text-nowrap ${r.estadoreserva === 'no_asistio' ? 'text-danger' : 'text-brand'}`}>
                    {soles(r.montoadelanto)} {r.estadoreserva === 'no_asistio' ? '(Retenido)' : '(Pagado)'}
                  </td>
                  <td>
                    <span className={`badge rounded-pill px-3 py-2 ${badgesReserva[r.estadoreserva][0]}`}>{badgesReserva[r.estadoreserva][1]}</span>
                  </td>
                  <td className="small fw-semibold">
                    {r.estadoreserva === 'confirmada' && (
                      <button type="button" className="btn btn-success btn-sm fw-semibold" onClick={() => registrarLlegada(r)}>Registrar llegada</button>
                    )}
                    {r.estadoreserva === 'asistio' && (
                      <span className="text-success">Llegó {horaCorta(r.horallegada)} · abono aplicado</span>
                    )}
                    {r.estadoreserva === 'no_asistio' && <span className="text-danger">Mesa liberada</span>}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {esAdmin && (
          <div className="text-center mt-4">
            <button type="button" className={`btn fw-semibold px-4 ${cerradas ? 'btn-success' : 'btn-danger'}`} onClick={() => setPidiendoCierre(true)}>
              {cerradas ? 'Reactivar reservas' : 'Cerrar reservas momentáneamente'}
            </button>
          </div>
        )}
      </section>

      <Modal show={reservando !== null} onHide={() => setReservando(null)} centered>
        <Modal.Header closeButton>
          <Modal.Title className="h5 fw-bold">Reservar Mesa #{reservando?.numero}</Modal.Title>
        </Modal.Header>
        <form className="form-brasa" onSubmit={confirmarReserva}>
          <Modal.Body>
            <p className="small text-muted">
              {fechaCorta(fecha)} · {nombreSede} · Mesa {reservando?.tipo} (hasta {reservando?.capacidad} pers.)
            </p>
            <div className="mb-3">
              <label htmlFor="res-nombre" className="form-label">Nombre completo del cliente</label>
              <input id="res-nombre" name="nombre" className="form-control" required minLength={5} />
            </div>
            <div className="mb-3">
              <label htmlFor="res-dni" className="form-label">DNI</label>
              <input id="res-dni" name="dni" className="form-control" required pattern="\d{8}" title="8 dígitos" maxLength={8} />
              <small className="text-muted">Si el DNI tiene cuenta, la reserva se enlaza a ella.</small>
            </div>
            <div className="row g-3">
              <div className="col-6">
                <label htmlFor="res-personas" className="form-label">Personas</label>
                <select id="res-personas" name="personas" className="form-select" required>
                  <option value="">Elegir</option>
                  {reservando && opcionesPersonas(tarifas, reservando).map((r) => (
                    <option key={r.hasta} value={r.hasta}>{r.texto} (S/ {r.monto})</option>
                  ))}
                </select>
              </div>
              <div className="col-6">
                <label htmlFor="res-hora" className="form-label">Hora</label>
                <select id="res-hora" name="hora" className="form-select" required>
                  <option value="">Elegir</option>
                  {HORAS.map((h) => <option key={h} value={h}>{h} hrs</option>)}
                </select>
              </div>
              <div className="col-12">
                <label htmlFor="res-metodo" className="form-label">Pago del adelanto recibido por</label>
                <select id="res-metodo" name="metodo" className="form-select">
                  {METODOS_TELEFONO.map((m) => <option key={m} value={m}>{m}</option>)}
                </select>
                <small className="text-muted">Confirma la reserva cuando hayas recibido el Yape o Plin del cliente.</small>
              </div>
            </div>
          </Modal.Body>
          <Modal.Footer>
            <button type="button" className="btn btn-light border" onClick={() => setReservando(null)}>Cancelar</button>
            <button type="submit" className="btn btn-brand" disabled={guardando}>{guardando ? 'Guardando...' : 'Confirmar reserva'}</button>
          </Modal.Footer>
        </form>
      </Modal>

      <ModalContrasena
        show={cancelando !== null}
        titulo={`Cancelar reserva ${cancelando?.codigo || ''}`}
        alConfirmar={cancelarReserva}
        alCerrar={() => setCancelando(null)}
      >
        <p className="small">
          Reserva de <strong>{cancelando?.nombrecliente}</strong>. La Mesa #{cancelando?.numero} volverá a estar habilitada
          el {fechaCorta(fecha)}.
        </p>
        {fecha === hoy ? (
          <p className="small text-danger fw-semibold">Es el mismo día de la reserva: el adelanto NO se devuelve (queda retenido).</p>
        ) : (
          <p className="small text-success fw-semibold">Se cancela con anticipación: se registra el reembolso del adelanto.</p>
        )}
      </ModalContrasena>

      <ModalContrasena
        show={pidiendoCierre}
        titulo={cerradas ? 'Reactivar reservas' : 'Cerrar reservas momentáneamente'}
        alConfirmar={cambiarCierre}
        alCerrar={() => setPidiendoCierre(false)}
      >
        {cerradas ? (
          <p className="small">Los clientes podrán volver a hacer reservas desde la web.</p>
        ) : (
          <ul className="small ps-3">
            <li>No se podrán hacer <strong>nuevas reservas</strong> hasta que las reactives.</li>
            <li>Las reservas ya registradas <strong>se mantienen</strong>.</li>
          </ul>
        )}
      </ModalContrasena>

      <Modal show={nuevaMesa} onHide={() => setNuevaMesa(false)} centered>
        <Modal.Header closeButton>
          <Modal.Title className="h5 fw-bold">Nueva Mesa · {nombreSede}</Modal.Title>
        </Modal.Header>
        <form className="form-brasa" onSubmit={registrarMesa}>
          <Modal.Body>
            <div className="mb-3">
              <label htmlFor="mesa-numero" className="form-label">N° de mesa (automático)</label>
              <input id="mesa-numero" className="form-control bg-light text-muted" value={siguienteNumero} readOnly />
            </div>
            <div>
              <label htmlFor="mesa-tipo" className="form-label">Tipo de mesa</label>
              <select id="mesa-tipo" name="tipo" className="form-select">
                <option value="normal">Normal (hasta 4 personas)</option>
                <option value="familiar">Familiar (hasta 8 personas)</option>
              </select>
            </div>
          </Modal.Body>
          <Modal.Footer>
            <button type="button" className="btn btn-light border" onClick={() => setNuevaMesa(false)}>Cancelar</button>
            <button type="submit" className="btn btn-brand">Registrar mesa</button>
          </Modal.Footer>
        </form>
      </Modal>

      <Modal show={configurando} onHide={() => setConfigurando(false)} size="lg" centered>
        <Modal.Header closeButton>
          <Modal.Title className="h5 fw-bold">Configurar mesas · {nombreSede}</Modal.Title>
        </Modal.Header>
        <Modal.Body>
          {avisoConfig && (
            <Alert variant={avisoConfig.variante} className="small" onClose={() => setAvisoConfig(null)} dismissible>
              {avisoConfig.texto}
            </Alert>
          )}

          {mesasConfig.map((m) => (
            <div key={m.idmesa} className="border rounded-3 p-2 px-3 mb-2">
              <div className="d-flex align-items-center gap-3">
                <div className="flex-grow-1">
                  <strong>Mesa #{m.numero}</strong>
                  <span className="small text-muted"> · {m.tipo === 'normal' ? 'Normal' : 'Familiar'}, hasta {m.capacidad}</span>
                  {m.estadomesa === 'mantenimiento' && <span className="badge rounded-pill badge-azul ms-2">En mantenimiento</span>}
                  <div className="small">
                    {m.pendientes.length > 0
                      ? <span className="text-danger">Reservas pendientes: {m.pendientes.map(fechaCorta).join(', ')}</span>
                      : <span className="text-success">Sin reservas pendientes</span>}
                  </div>
                </div>
                <button type="button" className="btn btn-light border btn-sm" title="Configurar"
                  onClick={() => setMesaConfig(mesaConfig === m.idmesa ? null : m.idmesa)}>
                  <img src="/iconos/gear-fill.svg" alt="Configurar" className="icono" />
                </button>
                <button type="button" className="btn btn-eliminar btn-sm" title="Eliminar" onClick={() => eliminarMesa(m)}>
                  <img src="/iconos/trash.svg" alt="Eliminar" className="icono" />
                </button>
              </div>

              {mesaConfig === m.idmesa && (
                <div className="d-flex flex-wrap gap-2 mt-2 pt-2 border-top">
                  <button type="button" className="btn btn-sm btn-light border fw-semibold" onClick={() => cambiarTipo(m)}>
                    Cambiar a mesa {m.tipo === 'normal' ? 'familiar' : 'normal'}
                  </button>
                  <button type="button" className="btn btn-sm btn-light border fw-semibold" onClick={() => cambiarMantenimiento(m)}>
                    {m.estadomesa === 'mantenimiento' ? 'Terminar mantenimiento' : 'Enviar a mantenimiento'}
                  </button>
                </div>
              )}
            </div>
          ))}
          <p className="small text-muted mb-0 mt-3">
            En mantenimiento la mesa no se puede reservar ningún día, pero las reservas ya hechas se mantienen.
          </p>
        </Modal.Body>
      </Modal>
    </>
  );
}

export default ReservasMesas;
