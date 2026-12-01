import React, { useEffect, useState } from 'react';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, Tooltip, Legend } from 'chart.js';
import { Bar } from 'react-chartjs-2';
import { API_URL } from '../../config';
import { fechaISO, sumarDias, fechaCorta, soles } from '../../utils/formato';
import { error as alertaError } from '../../utils/alertas';

ChartJS.register(CategoryScale, LinearScale, BarElement, Tooltip, Legend);

const POR_PAGINA = 10;

const COLOR_SALON = '#e4500e';
const COLOR_WEB = '#2a78d6';

const TIPOS = {
  reserva_consumo: { texto: 'Reserva + Consumo Local', grupo: 'Salón', estado: ['badge-abierto', 'Completado'] },
  venta_directa: { texto: 'Venta Directa sin Reserva', grupo: 'Salón', estado: ['badge-abierto', 'Completado'] },
  pedido_recojo: { texto: 'Pedido Web para Recoger', grupo: 'Web', estado: ['badge-abierto', 'Completado'] },
  retencion_noshow: { texto: 'Retención por No-Show', grupo: 'Web', estado: ['badge-amarillo', 'Retenido'] },
  retencion_cancelacion: { texto: 'Retención por Cancelación (mismo día)', grupo: 'Web', estado: ['badge-amarillo', 'Retenido'] },
  reembolso: { texto: 'Reembolso por Cancelación (con anticipación)', grupo: 'No suma', estado: ['badge-gris', 'Devuelto'] },
};

const RANGOS = {
  hoy: 'Hoy',
  7: 'Últimos 7 días',
  30: 'Últimos 30 días',
  mes: 'Este mes',
};

// Desde / hasta según el rango elegido
const calcularFechas = (rango) => {
  const hoy = fechaISO();
  if (rango === 'hoy') return [hoy, hoy];
  if (rango === '7') return [sumarDias(hoy, -6), hoy];
  if (rango === '30') return [sumarDias(hoy, -29), hoy];
  return [`${hoy.slice(0, 8)}01`, hoy];
};

const fechaHora = (texto) => {
  const fecha = new Date(texto.replace(' ', 'T'));
  return `${fecha.toLocaleDateString('es-PE', { day: '2-digit', month: 'short' })} · ${texto.slice(11, 16)}`;
};

function Reportes() {
  const [sedes, setSedes] = useState([]);
  const [idsede, setIdsede] = useState('');
  const [rango, setRango] = useState('7');
  const [reporte, setReporte] = useState(null);
  const [ventas, setVentas] = useState([]);
  const [cargando, setCargando] = useState(true);

  const [busqueda, setBusqueda] = useState('');
  const [filtroTipo, setFiltroTipo] = useState('');
  const [pagina, setPagina] = useState(1);

  useEffect(() => {
    fetch(`${API_URL}/sedes`)
      .then((res) => res.json())
      .then((data) => setSedes(data))
      .catch(() => setSedes([]));
  }, []);

  useEffect(() => {
    const cargar = async () => {
      setCargando(true);
      const [desde, hasta] = calcularFechas(rango);
      const filtros = `desde=${desde}&hasta=${hasta}&idsede=${idsede}`;
      try {
        const resReporte = await fetch(`${API_URL}/reportes?${filtros}`);
        setReporte(await resReporte.json());
        const resVentas = await fetch(`${API_URL}/ventas?${filtros}`);
        setVentas(await resVentas.json());
        setPagina(1);
      } catch (err) {
        alertaError('Sin conexión', 'No se pudo conectar con Laravel.');
      } finally {
        setCargando(false);
      }
    };
    cargar();
  }, [idsede, rango]);

  if (!reporte) {
    return <div className="card-brasa p-4 text-center text-muted">Cargando reportes...</div>;
  }

  const { totales, reservas, porDia, porTipo } = reporte;
  const cerradas = Number(reservas.asistieron) + Number(reservas.noasistieron);
  const asistencia = cerradas > 0 ? (Number(reservas.asistieron) * 100) / cerradas : null;

  const datosGrafico = {
    labels: porDia.map((d) => fechaCorta(d.fecha)),
    datasets: [
      {
        label: 'Salón (consumo con reserva + venta directa)',
        data: porDia.map((d) => d.salon),
        backgroundColor: COLOR_SALON,
        borderRadius: 4,
        maxBarThickness: 24,
      },
      {
        label: 'Web (pedidos para recoger + adelantos retenidos)',
        data: porDia.map((d) => d.web),
        backgroundColor: COLOR_WEB,
        borderRadius: 4,
        maxBarThickness: 24,
      },
    ],
  };

  const opcionesGrafico = {
    responsive: true,
    maintainAspectRatio: false,
    plugins: {
      legend: { position: 'bottom', labels: { boxWidth: 12, color: '#52514e' } },
      tooltip: {
        callbacks: {
          label: (contexto) => `${contexto.dataset.label}: ${soles(contexto.parsed.y)}`,
        },
      },
    },
    scales: {
      x: { grid: { display: false }, ticks: { color: '#898781' } },
      y: {
        beginAtZero: true,
        grid: { color: '#e1e0d9' },
        ticks: { color: '#898781', callback: (valor) => `S/ ${valor.toLocaleString('es-PE')}` },
      },
    },
  };

  const filtradas = ventas.filter((v) => {
    const q = busqueda.toLowerCase();
    const coincideTexto =
      v.cliente?.toLowerCase().includes(q) ||
      v.detalle?.toLowerCase().includes(q) ||
      v.codigoreserva?.toLowerCase().includes(q);
    const coincideTipo = filtroTipo === '' || v.tipo === filtroTipo;
    return coincideTexto && coincideTipo;
  });

  const totalPaginas = Math.max(1, Math.ceil(filtradas.length / POR_PAGINA));
  const paginaActual = Math.min(pagina, totalPaginas);
  const desdeFila = (paginaActual - 1) * POR_PAGINA;
  const visibles = filtradas.slice(desdeFila, desdeFila + POR_PAGINA);

  const resumenTipos = Object.keys(TIPOS).map((tipo) => {
    const fila = porTipo.find((t) => t.tipo === tipo);
    return { tipo, cantidad: fila ? Number(fila.cantidad) : 0, total: fila ? Number(fila.total) : 0 };
  });

  return (
    <>
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-4">
        <div>
          <h1 className="h3 fw-bold mb-1">Reportes y Ventas</h1>
          <p className="text-muted small mb-0">Ingresos por salón y web, asistencia a reservas e historial de caja.</p>
        </div>
        <div className="d-flex flex-wrap gap-2">
          <select className="form-select fw-semibold w-auto" aria-label="Sede" value={idsede} onChange={(e) => setIdsede(e.target.value)}>
            <option value="">Todas las sedes</option>
            {sedes.map((s) => <option key={s.idsede} value={s.idsede}>{s.nombre}</option>)}
          </select>
          <select className="form-select fw-semibold w-auto" aria-label="Periodo" value={rango} onChange={(e) => setRango(e.target.value)}>
            {Object.keys(RANGOS).map((r) => <option key={r} value={r}>{RANGOS[r]}</option>)}
          </select>
        </div>
      </div>

      <div className={`row g-3 mb-4 ${cargando ? 'opacity-50' : ''}`}>
        <div className="col-6 col-xl-3">
          <div className="card-brasa p-3 h-100">
            <p className="small text-muted fw-semibold mb-1">INGRESOS DEL PERIODO</p>
            <p className="fs-4 fw-bold mb-0">{soles(totales.ingresos)}</p>
            <p className="small text-muted mb-0">{totales.operaciones} operaciones</p>
          </div>
        </div>
        <div className="col-6 col-xl-3">
          <div className="card-brasa p-3 h-100">
            <p className="small text-muted fw-semibold mb-1"><span className="leyenda barra-salon" /> VENTAS EN SALÓN</p>
            <p className="fs-4 fw-bold mb-0">{soles(totales.salon)}</p>
          </div>
        </div>
        <div className="col-6 col-xl-3">
          <div className="card-brasa p-3 h-100">
            <p className="small text-muted fw-semibold mb-1"><span className="leyenda" style={{ background: COLOR_WEB }} /> VENTAS WEB</p>
            <p className="fs-4 fw-bold mb-0">{soles(totales.web)}</p>
            <p className="small text-muted mb-0">Devoluciones: {soles(totales.devoluciones)}</p>
          </div>
        </div>
        <div className="col-6 col-xl-3">
          <div className="card-brasa p-3 h-100">
            <p className="small text-muted fw-semibold mb-1">ASISTENCIA A RESERVAS</p>
            <p className="fs-4 fw-bold mb-0">{asistencia === null ? '—' : `${asistencia.toFixed(1)}%`}</p>
            <p className="small text-muted mb-0">
              {reservas.asistieron} llegaron · {reservas.noasistieron} no-show · {reservas.canceladas} canceladas
            </p>
          </div>
        </div>
      </div>

      <section className="card-brasa p-3 p-md-4 mb-4">
        <h2 className="h5 fw-bold mb-1">Ingresos por día (S/)</h2>
        <p className="small text-muted mb-3">
          {RANGOS[rango]} · {idsede ? sedes.find((s) => s.idsede === Number(idsede))?.nombre : 'todas las sedes'}.
          Pasa el mouse sobre una barra para ver el monto.
        </p>
        <div style={{ height: 300 }}>
          <Bar data={datosGrafico} options={opcionesGrafico} />
        </div>
        <details className="mt-3 small">
          <summary className="text-muted">Ver los datos del gráfico en tabla</summary>
          <table className="table table-sm mt-2 mb-0">
            <thead><tr><th>Día</th><th className="text-end">Salón</th><th className="text-end">Web</th><th className="text-end">Total</th></tr></thead>
            <tbody>
              {porDia.map((d) => (
                <tr key={d.fecha}>
                  <td>{fechaCorta(d.fecha)}</td>
                  <td className="text-end">{soles(d.salon)}</td>
                  <td className="text-end">{soles(d.web)}</td>
                  <td className="text-end fw-semibold">{soles(d.salon + d.web)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </details>
      </section>

      <section className="card-brasa p-3 p-md-4 mb-4">
        <h2 className="h5 fw-bold mb-1">Resumen por tipo de operación</h2>
        <p className="small text-muted mb-3">
          El adelanto de una reserva se cuenta cuando la reserva termina: dentro del consumo si el cliente llega,
          como retención si no llega o si cancela el mismo día. Si cancela con al menos un día de anticipación se le devuelve,
          por eso los reembolsos no suman a los ingresos.
        </p>
        <div className="table-responsive">
          <table className="table tabla-panel align-middle mb-0">
            <thead>
              <tr><th>Grupo</th><th>Tipo de operación</th><th className="text-end">Operaciones</th><th className="text-end">Monto</th></tr>
            </thead>
            <tbody>
              {resumenTipos.map((t) => (
                <tr key={t.tipo}>
                  <td className="text-muted">{TIPOS[t.tipo].grupo}</td>
                  <td className="fw-semibold">{TIPOS[t.tipo].texto}</td>
                  <td className="text-end">{t.cantidad}</td>
                  <td className={`text-end fw-bold ${t.tipo === 'reembolso' ? 'text-muted' : ''}`}>
                    {t.tipo === 'reembolso' ? `- ${soles(t.total)}` : soles(t.total)}
                  </td>
                </tr>
              ))}
              <tr>
                <td colSpan="3" className="fw-bold text-end">Ingresos del periodo</td>
                <td className="text-end fw-bold text-brand">{soles(totales.ingresos)}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section className="card-brasa p-3 p-md-4">
        <h2 className="h5 fw-bold mb-1">Histórico de Transacciones y Caja</h2>
        <p className="small text-muted mb-3">Cobros en salón, pedidos web, retenciones por inasistencia y reembolsos.</p>
        <div className="row g-2 mb-3">
          <div className="col-md-6">
            <input className="form-control form-control-sm" placeholder="🔍 Buscar por cliente, código de reserva o mesa..."
              value={busqueda} onChange={(e) => { setBusqueda(e.target.value); setPagina(1); }} />
          </div>
          <div className="col-md-6">
            <select className="form-select form-select-sm fw-semibold" aria-label="Operación" value={filtroTipo}
              onChange={(e) => { setFiltroTipo(e.target.value); setPagina(1); }}>
              <option value="">Todas las operaciones</option>
              {Object.keys(TIPOS).map((t) => <option key={t} value={t}>{TIPOS[t].texto}</option>)}
            </select>
          </div>
        </div>

        <div className="table-responsive">
          <table className="table tabla-panel align-middle mb-0">
            <thead>
              <tr>
                <th>Fecha / Hora</th>
                <th>Tipo de operación</th>
                <th>Cliente / Concepto</th>
                <th>Sede</th>
                <th>Método pago</th>
                <th className="text-end">Monto</th>
                <th>Estado</th>
              </tr>
            </thead>
            <tbody>
              {visibles.length === 0 && (
                <tr><td colSpan="7" className="text-center text-muted py-4">No hay movimientos en este periodo.</td></tr>
              )}
              {visibles.map((v) => (
                <tr key={v.idventa}>
                  <td className="fw-bold text-nowrap">{fechaHora(v.fecha)}</td>
                  <td className="text-muted">{TIPOS[v.tipo].texto}</td>
                  <td>
                    <span className="fw-bold">{v.cliente}</span>
                    <span className="text-muted small d-block">
                      {v.codigoreserva ? `${v.codigoreserva} · ` : ''}{v.detalle}
                      {v.tipo === 'reserva_consumo' && ` · incluye adelanto ${soles(v.montoadelanto)}`}
                    </span>
                  </td>
                  <td className="text-muted small">{v.sede}</td>
                  <td className="text-muted">{v.metodopago}</td>
                  <td className={`fw-bold text-nowrap text-end ${v.tipo === 'reembolso' ? 'text-muted' : ''}`}>
                    {v.tipo === 'reembolso' ? `- ${soles(v.monto)}` : soles(v.monto)}
                  </td>
                  <td>
                    <span className={`badge rounded-pill px-3 py-2 ${TIPOS[v.tipo].estado[0]}`}>{TIPOS[v.tipo].estado[1]}</span>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mt-3">
          <span className="small text-muted fw-semibold">
            Mostrando {filtradas.length === 0 ? 0 : desdeFila + 1} - {desdeFila + visibles.length} de {filtradas.length} movimientos
          </span>
          <div className="d-flex gap-2">
            <button type="button" className="btn btn-sm btn-light border" disabled={paginaActual === 1}
              onClick={() => setPagina(paginaActual - 1)}>◀</button>
            <span className="small align-self-center">Página {paginaActual} de {totalPaginas}</span>
            <button type="button" className="btn btn-sm btn-light border" disabled={paginaActual === totalPaginas}
              onClick={() => setPagina(paginaActual + 1)}>▶</button>
          </div>
        </div>
      </section>
    </>
  );
}

export default Reportes;
