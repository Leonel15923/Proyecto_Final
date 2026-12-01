import React, { useEffect, useState } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { Modal } from 'react-bootstrap';
import Mesacard from '../components/Mesacard';
import ModalPago from '../components/ModalPago';
import { useAuth } from '../context/AuthContext';
import { API_URL } from '../config';
import { fechaISO, sumarDias, fechaCorta, hora as horaCorta, soles } from '../utils/formato';
import { HORAS, montoAdelanto, opcionesPersonas } from '../utils/reservas';
import { error as alertaError } from '../utils/alertas';

const DIAS_SEMANA = ['Lu', 'Ma', 'Mi', 'Ju', 'Vi', 'Sá', 'Do'];
const DIAS_ANTICIPACION = 30; 

function Reservas() {
  const { usuario } = useAuth();
  const location = useLocation();
  const hoy = fechaISO();
  const primerDia = sumarDias(hoy, 1);  
  const ultimoDia = sumarDias(hoy, DIAS_ANTICIPACION); 
  const esCliente = usuario && usuario.rol === 'cliente';

  const [sedes, setSedes] = useState([]);
  const [tarifas, setTarifas] = useState([]);
  const [idsede, setIdsede] = useState('');
  const [mes, setMes] = useState(new Date(`${primerDia.slice(0, 8)}01T00:00:00`));
  const [dia, setDia] = useState('');
  const [hora, setHora] = useState('');
  const [mesas, setMesas] = useState([]);
  const [cargandoMesas, setCargandoMesas] = useState(false);
  const [idmesa, setIdmesa] = useState(null);
  const [personas, setPersonas] = useState('');
  const [acepta, setAcepta] = useState(false);
  const [pagando, setPagando] = useState(false);
  const [enviando, setEnviando] = useState(false);
  const [confirmada, setConfirmada] = useState(null);
  const [cerradas, setCerradas] = useState(false);

  useEffect(() => {
    const cargarDatos = async () => {
      try {
        const resSedes = await fetch(`${API_URL}/sedes`);
        const listaSedes = await resSedes.json();
        setSedes(listaSedes);

        const desdeLocales = listaSedes.find((s) => s.codigo === location.state?.sede);
        setIdsede(desdeLocales ? desdeLocales.idsede : listaSedes[0]?.idsede || '');

        const resTarifas = await fetch(`${API_URL}/tarifas`);
        setTarifas(await resTarifas.json());

        const resEstado = await fetch(`${API_URL}/configuracion/reservas`);
        const estado = await resEstado.json();
        setCerradas(!estado.abiertas);
      } catch (err) {
        alertaError('Sin conexión', 'No se pudo conectar con el servidor.');
      }
    };
    cargarDatos();
  }, []);

  const cargarMesas = async () => {
    if (!idsede || !dia) {
      setMesas([]);
      return;
    }
    setCargandoMesas(true);
    try {
      const res = await fetch(`${API_URL}/mesas?idsede=${idsede}&fecha=${dia}`);
      setMesas(await res.json());
    } catch (err) {
      setMesas([]);
    } finally {
      setCargandoMesas(false);
    }
  };

  useEffect(() => {
    setIdmesa(null);
    setPersonas('');
    cargarMesas();
  }, [idsede, dia]);

  if (!esCliente) {
    return (
      <div className="container py-5" style={{ maxWidth: 640 }}>
        <div className="card-brasa p-4 text-center">
          <h1 className="h4 fw-bold mb-2">Reservas web para clientes</h1>
          <p className="text-muted mb-3">
            Las reservas por teléfono o en el local se registran desde el panel, en <strong>Estado de Mesas</strong>.
          </p>
          <Link to="/admin/reservas" className="btn btn-brand px-4">Ir a Reservas & Mesas</Link>
        </div>
      </div>
    );
  }

  if (cerradas) {
    return (
      <div className="container py-5" style={{ maxWidth: 640 }}>
        <div className="card-brasa p-4 text-center">
          <h1 className="h4 fw-bold mb-2">Reservas no disponibles por el momento</h1>
          <p className="text-muted mb-3">
            Por ahora no estamos recibiendo reservas desde la web. Vuelve a intentarlo más tarde
            . Mientras tanto, puedes pedir para recoger en cualquiera de nuestros locales.
          </p>
          <Link to="/carta" className="btn btn-brand px-4">Ver Carta Web</Link>
        </div>
      </div>
    );
  }

  const anio = mes.getFullYear();
  const numeroMes = mes.getMonth();
  const diasDelMes = new Date(anio, numeroMes + 1, 0).getDate();
  const espaciosVacios = (new Date(anio, numeroMes, 1).getDay() + 6) % 7;
  const nombreMes = mes.toLocaleDateString('es-PE', { month: 'long', year: 'numeric' });
  const primerDiaDelMes = fechaISO(new Date(anio, numeroMes, 1));
  const primerDiaMesSiguiente = fechaISO(new Date(anio, numeroMes + 1, 1));
  const hayMesAnterior = primerDiaDelMes > primerDia;
  const hayMesSiguiente = primerDiaMesSiguiente <= ultimoDia;

  const mesa = mesas.find((m) => m.idmesa === idmesa);
  const sede = sedes.find((s) => s.idsede === Number(idsede));
  const precio = mesa && personas ? montoAdelanto(tarifas, mesa.tipo, Number(personas)) : null;
  const rango = mesa && personas ? opcionesPersonas(tarifas, mesa).find((r) => r.hasta === Number(personas)) : null;
  const completo = mesa && personas && dia && hora && acepta;

  const elegirMesa = (id) => {
    setIdmesa(id === idmesa ? null : id);
    setPersonas('');
  };

  const estadoTarjeta = (m) => {
    if (m.idmesa === idmesa) return 'seleccionada';
    return m.estado === 'habilitada' ? 'disponible' : m.estado;
  };

  const reservar = async (metodopago) => {
    setEnviando(true);
    try {
      const res = await fetch(`${API_URL}/reservas`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify({
          canal: 'web',
          idcliente: usuario.id,
          idmesa,
          fechareserva: dia,
          horareserva: hora,
          cantidadpersonas: Number(personas),
          metodopago,
        }),
      });
      const data = await res.json();
      setPagando(false);

      if (!res.ok) {
        alertaError('No se pudo reservar', data.message);
        cargarMesas();
        return;
      }

      setConfirmada({ ...data.data, numero: mesa.numero, sede: sede?.nombre, personasTexto: rango?.texto });
      setIdmesa(null);
      setPersonas('');
      setAcepta(false);
      cargarMesas();
    } catch (err) {
      setPagando(false);
      alertaError('Sin conexión', 'No se pudo conectar con el servidor.');
    } finally {
      setEnviando(false);
    }
  };

  return (
    <div className="container-fluid px-0">
      <div className="row g-0">

        <aside className="col-lg-3 reservas-sidebar p-3 p-xl-4" data-bs-theme="dark">
          <h1 className="h4 fw-bold mb-3">Reservas</h1>

          <div className="fila-reserva mb-2">
            <label htmlFor="sede-reserva">Sede</label>
            <select id="sede-reserva" className="form-select" value={idsede} onChange={(e) => setIdsede(e.target.value)}>
              {sedes.map((s) => <option key={s.idsede} value={s.idsede}>{s.nombre}</option>)}
            </select>
          </div>

          <div className="fila-reserva mb-2">
            <span>Día</span>
            <span className="text-white-50 small">{dia ? fechaCorta(dia) : 'Elegir'}</span>
          </div>
          <div className="calendario p-2">
            <div className="d-flex justify-content-between align-items-center mb-2">
              <button type="button" className="btn btn-sm btn-light py-0" disabled={!hayMesAnterior}
                onClick={() => setMes(new Date(anio, numeroMes - 1, 1))}>◀</button>
              <p className="fw-bold text-uppercase small mb-0">{nombreMes}</p>
              <button type="button" className="btn btn-sm btn-light py-0" disabled={!hayMesSiguiente}
                onClick={() => setMes(new Date(anio, numeroMes + 1, 1))}>▶</button>
            </div>
            <div className="calendario-grid">
              {DIAS_SEMANA.map((d) => <span key={d} className="calendario-semana">{d}</span>)}
              {Array.from({ length: espaciosVacios }, (_, i) => <span key={`vacio-${i}`} />)}
              {Array.from({ length: diasDelMes }, (_, i) => i + 1).map((numero) => {
                const fecha = fechaISO(new Date(anio, numeroMes, numero));
                const permitido = fecha >= primerDia && fecha <= ultimoDia;
                return (
                  <button
                    key={numero}
                    type="button"
                    className={`calendario-dia ${dia === fecha ? 'activo' : ''} ${permitido ? '' : 'text-muted opacity-50'}`}
                    disabled={!permitido}
                    onClick={() => setDia(fecha)}
                  >
                    {numero}
                  </button>
                );
              })}
            </div>
          </div>
          <p className="small text-white-50 mt-1 mb-2">Puedes reservar desde mañana hasta el {fechaCorta(ultimoDia)}</p>

          <div className="fila-reserva mb-2">
            <label htmlFor="hora-reserva">Hora</label>
            <select id="hora-reserva" className="form-select" value={hora} onChange={(e) => setHora(e.target.value)}>
              <option value="">Elegir</option>
              {HORAS.map((h) => <option key={h} value={h}>{h} hrs</option>)}
            </select>
          </div>

          <div className="fila-reserva mb-4">
            <label htmlFor="personas-reserva">Personas</label>
            <select id="personas-reserva" className="form-select" value={personas}
              onChange={(e) => setPersonas(e.target.value)} disabled={!mesa}>
              <option value="">{mesa ? 'Elegir' : 'Elige una mesa'}</option>
              {mesa && opcionesPersonas(tarifas, mesa).map((r) => (
                <option key={r.hasta} value={r.hasta}>{r.texto} (S/ {r.monto})</option>
              ))}
            </select>
          </div>

          <div className="caja-oscura p-3 mb-3">
            <p className="fw-bold text-amarillo small mb-1">⏱ 15 mins de tolerancia</p>
            <p className="small text-white-50 mb-0">De no llegar a tiempo, la reserva se libera y el adelanto no se devuelve.</p>
          </div>

          <div className="caja-oscura caja-resumen p-3 mb-3">
            <p className="text-white-50 fw-bold mb-1 small">RESUMEN RESERVA:</p>
            {mesa ? (
              <>
                <p className="fw-bold mb-1">Mesa #{mesa.numero} - Salón Principal {rango && `(${rango.texto})`}</p>
                <p className="small mb-0">{dia ? fechaCorta(dia) : 'Día por elegir'} • {hora ? `${hora} hrs` : 'Hora por elegir'}</p>
                <p className="small fw-semibold mb-0">{sede?.nombre}</p>
              </>
            ) : (
              <p className="small mb-0">Elige un día y una mesa disponible.</p>
            )}
          </div>

          <div className="form-check mb-3">
            <input id="acepto-terminos" type="checkbox" className="form-check-input" checked={acepta}
              onChange={(e) => setAcepta(e.target.checked)} />
            <label htmlFor="acepto-terminos" className="form-check-label small fw-semibold">
              Acepto términos y condiciones
            </label>
          </div>

          <button type="button" className="btn btn-brand w-100 fw-bold py-2" disabled={!completo} onClick={() => setPagando(true)}>
            PAGAR ADELANTO<br />{precio ? soles(precio) : 'S/ --'}
          </button>
          {!completo && <p className="small text-white-50 mt-2 mb-0">Elige día, mesa, personas, hora y acepta los términos.</p>}
        </aside>

        <div className="col-lg-9 p-3 p-md-5">
          <h2 className="h3 fw-bold mb-1">Elige tu Mesa en el Salón Principal</h2>
          <p className="text-muted small mb-4">
            {sede?.nombre || 'Sede'} · {dia ? fechaCorta(dia) : 'elige un día en el calendario'} —
            las reservas se hacen con al menos un día de anticipación.
          </p>

          {!dia ? (
            <div className="card-brasa p-4 text-center text-muted mb-4">Elige un día para ver las mesas disponibles.</div>
          ) : cargandoMesas ? (
            <div className="card-brasa p-4 text-center text-muted mb-4">Cargando mesas...</div>
          ) : (
            <div className="row g-4 mb-4">
              {mesas.map((m) => (
                <div className="col-md-6 col-xl-4" key={m.idmesa}>
                  <Mesacard mesa={m} estado={estadoTarjeta(m)} alElegir={elegirMesa} />
                </div>
              ))}
            </div>
          )}

          <p className="small text-muted">
            <Link to="/legal#terminos" target="_blank" className="text-brand fw-semibold">Términos y Condiciones</Link>:
            declaro que asistirán las personas indicadas (aforo estricto por reserva: no se permitirán personas adicionales).
          </p>
        </div>
      </div>

      <ModalPago
        show={pagando}
        total={precio || 0}
        detalle={mesa ? `Adelanto · Mesa #${mesa.numero} · ${fechaCorta(dia)} ${hora} hrs · ${sede?.nombre}` : ''}
        procesando={enviando}
        alConfirmar={reservar}
        alCerrar={() => setPagando(false)}
      />

      <Modal show={confirmada !== null} onHide={() => setConfirmada(null)} centered>
        <Modal.Header closeButton>
          <Modal.Title className="h5 fw-bold">¡Reserva confirmada! 🎉</Modal.Title>
        </Modal.Header>
        <Modal.Body className="text-center">
          {confirmada && (
            <>
              <p className="fw-bold text-brand fs-5 mb-1">{confirmada.codigo}</p>
              <p className="mb-1">Mesa #{confirmada.numero} - Salón Principal · {confirmada.personasTexto}</p>
              <p className="mb-1">{fechaCorta(confirmada.fechareserva)} · {horaCorta(confirmada.horareserva)} hrs · {confirmada.sede}</p>
              <p className="mb-1">A nombre de <strong>{confirmada.nombrecliente}</strong></p>
              <p className="precio fs-4 mb-1">Adelanto pagado: {soles(confirmada.montoadelanto)}</p>
              <p className="small text-muted">
                Pagado con {confirmada.metodopago}. Tienes 15 minutos de tolerancia. Si cancelas hasta un día antes,
                te devolvemos el adelanto.
              </p>
              <button type="button" className="btn btn-brand px-4" onClick={() => setConfirmada(null)}>Entendido</button>
            </>
          )}
        </Modal.Body>
      </Modal>
    </div>
  );
}

export default Reservas;
