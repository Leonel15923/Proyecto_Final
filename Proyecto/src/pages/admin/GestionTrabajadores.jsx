import React, { useEffect, useState } from 'react';
import { useOutletContext } from 'react-router-dom';
import { Modal } from 'react-bootstrap';
import { API_URL } from '../../config';
import { confirmar, error as alertaError } from '../../utils/alertas';

const POR_PAGINA = 5;

const CARGOS = ['Administrador', 'Recepción', 'Cajero', 'Chef', 'Mozo', 'Supervisor de sede'];
const TURNOS = [
  'Tarde (10:00 hrs - 16:00 hrs)',
  'Noche (16:00 hrs - 22:00 hrs)',
];

function GestionTrabajadores() {
  const avisar = useOutletContext();
  const [trabajadores, setTrabajadores] = useState([]);
  const [sedes, setSedes] = useState([]);
  const [cargando, setCargando] = useState(true);

  const [busqueda, setBusqueda] = useState('');
  const [filtroRol, setFiltroRol] = useState('Todos');
  const [filtroTurno, setFiltroTurno] = useState('Todos');
  const [filtroEstado, setFiltroEstado] = useState('Todos');
  const [filtroSede, setFiltroSede] = useState('Todos');
  const [pagina, setPagina] = useState(1);

  const [formulario, setFormulario] = useState(null);
  const [nombres, setNombres] = useState('');
  const [dni, setDni] = useState('');
  const [telefono, setTelefono] = useState('');
  const [correo, setCorreo] = useState('');
  const [usuarioLogin, setUsuarioLogin] = useState('');
  const [clave, setClave] = useState('');
  const [verClave, setVerClave] = useState(false);
  const [cargo, setCargo] = useState(CARGOS[1]);
  const [turno, setTurno] = useState(TURNOS[0]);
  const [idsede, setIdsede] = useState('');
  const [estadotrabajador, setEstadotrabajador] = useState(1);
  const [errorForm, setErrorForm] = useState('');
  const [guardando, setGuardando] = useState(false);

  const esNuevo = formulario === 'nuevo';

  const nombreSede = (id) => {
    if (!id) return 'Todas las sedes';
    const sede = sedes.find((s) => s.idsede === Number(id));
    return sede ? sede.nombre : '—';
  };

  // 1. READ
  const cargarTrabajadores = async () => {
    try {
      setCargando(true);
      const res = await fetch(`${API_URL}/trabajadores`);
      const data = await res.json();
      setTrabajadores(Array.isArray(data) ? data : []);
    } catch (err) {
      console.error('Error al cargar trabajadores:', err);
      alertaError('Sin conexión', 'No se pudo conectar con Laravel. Revisa que Apache y MySQL estén encendidos.');
    } finally {
      setCargando(false);
    }
  };

  const cargarSedes = async () => {
    try {
      const res = await fetch(`${API_URL}/sedes`);
      const data = await res.json();
      setSedes(Array.isArray(data) ? data : []);
    } catch (err) {
      console.error('Error al cargar sedes:', err);
    }
  };

  useEffect(() => {
    cargarTrabajadores();
    cargarSedes();
  }, []);

  const abrirNuevo = () => {
    setNombres('');
    setDni('');
    setTelefono('');
    setCorreo('');
    setUsuarioLogin('');
    setClave('');
    setVerClave(false);
    setCargo(CARGOS[1]);
    setTurno(TURNOS[0]);
    setIdsede(sedes.length > 0 ? sedes[0].idsede : '');
    setEstadotrabajador(1);
    setErrorForm('');
    setFormulario('nuevo');
  };

  const abrirEditar = (t) => {
    setNombres(t.nombres || '');
    setDni(t.dni || '');
    setTelefono(t.telefono || '');
    setCorreo(t.correo || '');
    setUsuarioLogin(t.usuario || '');
    setClave('');
    setVerClave(false);
    setCargo(t.cargo || CARGOS[1]);
    setTurno(t.turno || TURNOS[0]);
    setIdsede(t.idsede || '');
    setEstadotrabajador(Number(t.estadotrabajador));
    setErrorForm('');
    setFormulario(t);
  };

  const armarDatos = (t, nuevoEstado) => ({
    nombres: t.nombres.trim(),
    dni: t.dni.trim(),
    telefono: t.telefono.trim(),
    correo: t.correo.trim(),
    usuario: t.usuario.trim(),
    clave: t.clave || '',
    cargo: t.cargo,
    turno: t.turno,
    idsede: t.cargo === 'Administrador' && !t.idsede ? null : t.idsede,
    estadotrabajador: nuevoEstado,
  });

  // 2 y 3. CREATE (POST) / UPDATE (PUT)
  const guardar = async (e) => {
    e.preventDefault();
    setErrorForm('');
    setGuardando(true);

    try {
      const url = esNuevo
        ? `${API_URL}/trabajadores`
        : `${API_URL}/trabajadores/${formulario.idtrabajador}`;
      const method = esNuevo ? 'POST' : 'PUT';

      const datos = armarDatos(
        { nombres, dni, telefono, correo, usuario: usuarioLogin, clave, cargo, turno, idsede },
        Number(estadotrabajador)
      );

      const res = await fetch(url, {
        method,
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify(datos),
      });
      const data = await res.json();

      if (!res.ok) {
        setErrorForm(data.message || 'Ocurrió un error al guardar el trabajador.');
        return;
      }

      avisar(esNuevo ? 'Trabajador registrado.' : 'Cambios guardados correctamente.');
      setFormulario(null);
      cargarTrabajadores();
    } catch (err) {
      console.error('Error al guardar trabajador:', err);
      setErrorForm('Error de conexión con Laravel.');
    } finally {
      setGuardando(false);
    }
  };

  const cambiarEstado = async (t) => {
    const activo = Number(t.estadotrabajador) === 1;

    if (activo) {
      const ok = await confirmar(`¿Desactivar a ${t.nombres}?`, 'No podrá iniciar sesión hasta que lo vuelvas a activar.', 'Sí, desactivar');
      if (!ok) return;
    }

    const nuevoEstado = activo ? 0 : 1;
    const datos = armarDatos({ ...t, clave: '' }, nuevoEstado);

    try {
      const res = await fetch(`${API_URL}/trabajadores/${t.idtrabajador}`, {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify(datos),
      });
      const data = await res.json();

      if (res.ok) {
        setTrabajadores((prev) =>
          prev.map((item) =>
            item.idtrabajador === t.idtrabajador ? { ...item, estadotrabajador: nuevoEstado } : item
          )
        );
        avisar(nuevoEstado === 1 ? `${t.nombres} activado.` : `${t.nombres} desactivado.`);
      } else {
        alertaError('No se pudo cambiar el estado', data.message);
      }
    } catch (err) {
      console.error('Error al cambiar estado:', err);
      alertaError('Sin conexión', 'Error de conexión con Laravel.');
    }
  };

  // 4. DELETE
  const eliminar = async (t) => {
    const ok = await confirmar(`¿Eliminar a ${t.nombres}?`, 'Se borrará permanentemente.', 'Sí, eliminar');
    if (!ok) return;

    try {
      const res = await fetch(`${API_URL}/trabajadores/${t.idtrabajador}`, {
        method: 'DELETE',
        headers: { Accept: 'application/json' },
      });
      const data = await res.json();

      if (res.ok) {
        avisar(data.message || 'Trabajador eliminado.');
        setTrabajadores((prev) => prev.filter((item) => item.idtrabajador !== t.idtrabajador));
      } else {
        alertaError('No se pudo eliminar', data.message);
      }
    } catch (err) {
      console.error('Error al eliminar trabajador:', err);
      alertaError('Sin conexión', 'Error de conexión al intentar eliminar.');
    }
  };

  const filtrados = trabajadores.filter((t) => {
    const q = busqueda.toLowerCase();
    const coincideTexto =
      t.nombres?.toLowerCase().includes(q) ||
      t.dni?.toLowerCase().includes(q) ||
      t.usuario?.toLowerCase().includes(q) ||
      t.correo?.toLowerCase().includes(q) ||
      t.cargo?.toLowerCase().includes(q);
    const coincideRol = filtroRol === 'Todos' || t.cargo === filtroRol;
    const coincideTurno =
      filtroTurno === 'Todos' || t.turno?.toLowerCase().startsWith(filtroTurno.toLowerCase());
    const estadoTexto = Number(t.estadotrabajador) === 1 ? 'Activo' : 'Inactivo';
    const coincideEstado = filtroEstado === 'Todos' || estadoTexto === filtroEstado;
    const coincideSede = filtroSede === 'Todos' || String(t.idsede) === filtroSede;

    return coincideTexto && coincideRol && coincideTurno && coincideEstado && coincideSede;
  });

  const totalPaginas = Math.max(1, Math.ceil(filtrados.length / POR_PAGINA));
  const paginaActual = Math.min(pagina, totalPaginas);
  const desde = (paginaActual - 1) * POR_PAGINA;
  const visibles = filtrados.slice(desde, desde + POR_PAGINA);

  return (
    <>
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-3">
        <div>
          <h1 className="h3 fw-bold mb-1">Gestión de Trabajadores</h1>
          <p className="text-muted small mb-0">
            Control de personal, cargos, turnos y accesos. Solo <strong>Administrador</strong> y <strong>Recepción</strong> pueden entrar al panel.
          </p>
        </div>
        <button type="button" className="btn btn-brand fw-semibold px-4" onClick={abrirNuevo}>
          + Nuevo Trabajador
        </button>
      </div>

      <div className="row g-2 mb-4">
        <div className="col-lg-4">
          <input
            className="form-control"
            placeholder="Buscar por nombre, DNI, usuario o cargo..."
            value={busqueda}
            onChange={(e) => { setBusqueda(e.target.value); setPagina(1); }}
          />
        </div>
        <div className="col-6 col-lg-2">
          <select className="form-select fw-semibold" aria-label="Cargo" value={filtroRol}
            onChange={(e) => { setFiltroRol(e.target.value); setPagina(1); }}>
            <option value="Todos">Cargo: Todos</option>
            {CARGOS.map((c) => <option key={c} value={c}>{c}</option>)}
          </select>
        </div>
        <div className="col-6 col-lg-2">
          <select className="form-select fw-semibold" aria-label="Turno" value={filtroTurno}
            onChange={(e) => { setFiltroTurno(e.target.value); setPagina(1); }}>
            <option value="Todos">Turno: Todos</option>
            <option value="Tarde">Tarde</option>
            <option value="Noche">Noche</option>
          </select>
        </div>
        <div className="col-6 col-lg-2">
          <select className="form-select fw-semibold" aria-label="Estado" value={filtroEstado}
            onChange={(e) => { setFiltroEstado(e.target.value); setPagina(1); }}>
            <option value="Todos">Estado: Todos</option>
            <option value="Activo">Activo</option>
            <option value="Inactivo">Inactivo</option>
          </select>
        </div>
        <div className="col-6 col-lg-2">
          <select className="form-select fw-semibold" aria-label="Sede" value={filtroSede}
            onChange={(e) => { setFiltroSede(e.target.value); setPagina(1); }}>
            <option value="Todos">Sede: Todas</option>
            {sedes.map((s) => <option key={s.idsede} value={String(s.idsede)}>{s.nombre}</option>)}
          </select>
        </div>
      </div>

      {cargando ? (
        <div className="card-brasa p-4 text-center text-muted">Cargando trabajadores...</div>
      ) : visibles.length === 0 ? (
        <div className="card-brasa p-4 text-center text-muted">No se encontraron trabajadores.</div>
      ) : (
        visibles.map((t) => {
          const activo = Number(t.estadotrabajador) === 1;
          return (
            <div key={t.idtrabajador} className="card-brasa p-3 mb-3">
              <div className="d-flex flex-wrap align-items-center gap-3 mb-3">
                <strong>👤 {t.nombres}</strong>
                <span className="small text-muted">DNI: <strong className="text-dark">{t.dni}</strong></span>
                <span className="small text-muted">Usuario: <strong className="text-dark">{t.usuario}</strong></span>
                {activo ? (
                  <span className="badge rounded-pill badge-abierto px-3 py-2 ms-auto">● Activo</span>
                ) : (
                  <span className="badge rounded-pill badge-gris px-3 py-2 ms-auto">● Inactivo</span>
                )}
              </div>

              <div className="row g-3 small">
                <div className="col-md-3">
                  <span className="text-muted d-block">Cargo:</span>
                  <strong>{t.cargo}</strong>
                </div>
                <div className="col-md-3">
                  <span className="text-muted d-block">Turno:</span>
                  <span>{t.turno}</span>
                </div>
                <div className="col-md-3">
                  <span className="text-muted d-block">Contacto:</span>
                  <span className="d-block">📞 {t.telefono}</span>
                  <span className="text-break">{t.correo}</span>
                </div>
                <div className="col-md-3">
                  <span className="text-muted d-block">Sede:</span>
                  <strong>{nombreSede(t.idsede)}</strong>
                </div>
              </div>

              <div className="d-flex flex-wrap gap-2 mt-3">
                <button type="button" className="btn btn-sm btn-light border fw-semibold px-3" onClick={() => abrirEditar(t)}>
                  Editar
                </button>
                <button
                  type="button"
                  className={`btn btn-sm fw-semibold px-3 ${activo ? 'btn-outline-secondary' : 'btn-outline-success'}`}
                  onClick={() => cambiarEstado(t)}
                >
                  {activo ? 'Desactivar' : 'Activar'}
                </button>
                <button type="button" className="btn btn-sm btn-eliminar fw-semibold px-3" onClick={() => eliminar(t)}>
                  Eliminar
                </button>
              </div>
            </div>
          );
        })
      )}

      <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mt-4">
        <span className="small text-muted fw-semibold">
          Mostrando {filtrados.length === 0 ? 0 : desde + 1} - {desde + visibles.length} de {filtrados.length} trabajadores
        </span>
        <div className="d-flex gap-2">
          <button type="button" className="btn btn-sm btn-light border" disabled={paginaActual === 1}
            onClick={() => setPagina(paginaActual - 1)}>◀</button>
          {Array.from({ length: totalPaginas }, (_, i) => i + 1).map((n) => (
            <button key={n} type="button"
              className={`btn btn-sm ${n === paginaActual ? 'btn-brand' : 'btn-light border'}`}
              onClick={() => setPagina(n)}>{n}</button>
          ))}
          <button type="button" className="btn btn-sm btn-light border" disabled={paginaActual === totalPaginas}
            onClick={() => setPagina(paginaActual + 1)}>▶</button>
        </div>
      </div>

      <Modal show={formulario !== null} onHide={() => setFormulario(null)} centered size="lg">
        <Modal.Header closeButton>
          <Modal.Title className="h5 fw-bold">{esNuevo ? 'Nuevo Trabajador' : 'Editar Trabajador'}</Modal.Title>
        </Modal.Header>
        <form className="form-brasa" onSubmit={guardar}>
          <Modal.Body>
            {errorForm && <div className="alert alert-danger py-2 small">{errorForm}</div>}

            <p className="fw-bold small text-muted mb-2">DATOS PERSONALES</p>
            <div className="row g-3 mb-3">
              <div className="col-md-6">
                <label htmlFor="trab-nombre" className="form-label">Nombre completo</label>
                <input id="trab-nombre" className="form-control" value={nombres}
                  onChange={(e) => setNombres(e.target.value)} required />
              </div>
              <div className="col-md-3">
                <label htmlFor="trab-dni" className="form-label">DNI</label>
                <input id="trab-dni" className="form-control" maxLength={8} pattern="\d{8}" title="8 dígitos"
                  value={dni} onChange={(e) => setDni(e.target.value)} required />
              </div>
              <div className="col-md-3">
                <label htmlFor="trab-telefono" className="form-label">Teléfono</label>
                <input id="trab-telefono" className="form-control" maxLength={9} pattern="\d{9}" title="9 dígitos"
                  placeholder="987654321" value={telefono} onChange={(e) => setTelefono(e.target.value)} required />
              </div>
              <div className="col-md-6">
                <label htmlFor="trab-correo" className="form-label">Correo</label>
                <input id="trab-correo" type="email" className="form-control" value={correo}
                  onChange={(e) => setCorreo(e.target.value)} required />
              </div>
            </div>

            <p className="fw-bold small text-muted mb-2">ACCESO AL SISTEMA</p>
            <div className="row g-3 mb-3">
              <div className="col-md-6">
                <label htmlFor="trab-usuario" className="form-label">Usuario</label>
                <input id="trab-usuario" className="form-control" placeholder="Ej. lparedes" maxLength={50}
                  pattern="[A-Za-z0-9_\-]+" title="Solo letras, números, - y _ (sin espacios)"
                  value={usuarioLogin} onChange={(e) => setUsuarioLogin(e.target.value)} required />
              </div>
              <div className="col-md-6">
                <label htmlFor="trab-clave" className="form-label">
                  {esNuevo ? 'Contraseña' : 'Nueva contraseña'}
                </label>
                <div className="input-group">
                  <input id="trab-clave" type={verClave ? 'text' : 'password'} className="form-control"
                    minLength={6} required={esNuevo}
                    placeholder={esNuevo ? 'Mínimo 6 caracteres' : 'Dejar vacío para no cambiarla'}
                    value={clave} onChange={(e) => setClave(e.target.value)} />
                  <button type="button" className="btn btn-outline-secondary" onClick={() => setVerClave(!verClave)}>
                    {verClave ? '👁️‍🗨️' : '👁️'}
                  </button>
                </div>
              </div>
            </div>

            <p className="fw-bold small text-muted mb-2">PUESTO</p>
            <div className="row g-3">
              <div className="col-md-4">
                <label htmlFor="trab-cargo" className="form-label">Cargo</label>
                <select id="trab-cargo" className="form-select" value={cargo}
                  onChange={(e) => {
                    setCargo(e.target.value);
                    if (e.target.value !== 'Administrador' && !idsede && sedes.length > 0) setIdsede(sedes[0].idsede);
                  }}>
                  {CARGOS.map((c) => <option key={c} value={c}>{c}</option>)}
                </select>
              </div>
              <div className="col-md-4">
                <label htmlFor="trab-turno" className="form-label">Turno</label>
                <select id="trab-turno" className="form-select" value={turno} onChange={(e) => setTurno(e.target.value)}>
                  {TURNOS.map((tur) => <option key={tur} value={tur}>{tur}</option>)}
                </select>
              </div>
              <div className="col-md-4">
                <label htmlFor="trab-sede" className="form-label">Sede</label>
                <select id="trab-sede" className="form-select" value={idsede} onChange={(e) => setIdsede(e.target.value)}>
                  {cargo === 'Administrador' && <option value="">Todas las sedes</option>}
                  {sedes.map((s) => <option key={s.idsede} value={s.idsede}>{s.nombre}</option>)}
                </select>
              </div>
            </div>
          </Modal.Body>
          <Modal.Footer>
            <button type="button" className="btn btn-light border" onClick={() => setFormulario(null)}>Cancelar</button>
            <button type="submit" className="btn btn-brand" disabled={guardando}>
              {guardando ? 'Guardando...' : esNuevo ? 'Registrar trabajador' : 'Confirmar cambios'}
            </button>
          </Modal.Footer>
        </form>
      </Modal>
    </>
  );
}

export default GestionTrabajadores;
