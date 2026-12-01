import React, { useEffect, useState } from 'react';
import { useOutletContext } from 'react-router-dom';
import { Modal } from 'react-bootstrap';
import { useAuth } from '../../context/AuthContext';
import { API_URL } from '../../config';
import { confirmar, error as alertaError } from '../../utils/alertas';

const POR_PAGINA = 10;

const iniciales = (nombre) =>
  (nombre || 'CL')
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((p) => p[0]?.toUpperCase() || '')
    .join('');

const limpiarArroba = (usuario) => (usuario || '').replace(/^@+/, '');

function GestionClientes() {
  const avisar = useOutletContext();
  const { usuario } = useAuth();
  const [clientes, setClientes] = useState([]);
  const [cargando, setCargando] = useState(true);

  const [busqueda, setBusqueda] = useState('');
  const [filtroEstado, setFiltroEstado] = useState('Todos');
  const [orden, setOrden] = useState('recientes');
  const [pagina, setPagina] = useState(1);

  const [formulario, setFormulario] = useState(null);
  const [dni, setDni] = useState('');
  const [nombres, setNombres] = useState('');
  const [usuarioLogin, setUsuarioLogin] = useState('');
  const [telefono, setTelefono] = useState('');
  const [correo, setCorreo] = useState('');
  const [direccion, setDireccion] = useState('');
  const [clave, setClave] = useState('');
  const [estadocliente, setEstadocliente] = useState(1);
  const [errorForm, setErrorForm] = useState('');
  const [guardando, setGuardando] = useState(false);

  const esNuevo = formulario === 'nuevo';

  // 1. READ (GET)
  const cargarClientes = async () => {
    try {
      setCargando(true);
      const res = await fetch(`${API_URL}/clientes`);
      const data = await res.json();
      setClientes(Array.isArray(data) ? data : []);
    } catch (error) {
      console.error('Error al cargar clientes:', error);
      alertaError('Sin conexión', 'No se pudo conectar con Laravel. Verifica que Apache y MySQL estén encendidos.');
    } finally {
      setCargando(false);
    }
  };

  useEffect(() => {
    cargarClientes();
  }, []);

  const abrirNuevo = () => {
    setDni('');
    setNombres('');
    setUsuarioLogin('');
    setTelefono('');
    setCorreo('');
    setDireccion('');
    setClave('');
    setEstadocliente(1);
    setErrorForm('');
    setFormulario('nuevo');
  };

  const abrirEditar = (c) => {
    setDni(c.dni || '');
    setNombres(c.nombres || '');
    setUsuarioLogin(limpiarArroba(c.usuario_login));
    setTelefono(c.telefono || '');
    setCorreo(c.correo || '');
    setDireccion(c.direccion === 'Sin datos' ? '' : c.direccion || '');
    setClave('');
    setEstadocliente(Number(c.estadocliente));
    setErrorForm('');
    setFormulario(c);
  };

  // 2 y 3. CREATE (POST) / UPDATE (PUT)
  const guardar = async (e) => {
    e.preventDefault();
    setErrorForm('');
    setGuardando(true);

    try {
      const url = esNuevo
        ? `${API_URL}/clientes`
        : `${API_URL}/clientes/${formulario.idcliente}`;
      const method = esNuevo ? 'POST' : 'PUT';

      const payload = {
        dni: dni.trim(),
        nombres: nombres.trim(),
        usuario_login: limpiarArroba(usuarioLogin.trim()),
        telefono: telefono.trim(),
        correo: correo.trim(),
        direccion: direccion.trim(),
        clave: clave.trim(),
        estadocliente: Number(estadocliente),
        usuario: usuario.id,
      };

      const res = await fetch(url, {
        method,
        headers: {
          'Content-Type': 'application/json',
          Accept: 'application/json',
        },
        body: JSON.stringify(payload),
      });

      const data = await res.json();

      if (!res.ok) {
        setErrorForm(data.message || 'Ocurrió un error al guardar el cliente.');
        return;
      }

      avisar(esNuevo ? 'Cliente registrado en la base de datos.' : 'Cambios guardados correctamente.');
      setFormulario(null);
      cargarClientes();
    } catch (error) {
      console.error('Error al guardar cliente:', error);
      setErrorForm('Error de conexión con Laravel.');
    } finally {
      setGuardando(false);
    }
  };

  // 4. DELETE
  const eliminar = async (cliente) => {
    const ok = await confirmar(
      `¿Eliminar la cuenta de ${cliente.nombres}?`,
      'Sus reservas se conservan con su nombre y DNI.',
      'Sí, eliminar'
    );
    if (!ok) return;

    try {
      const res = await fetch(`${API_URL}/clientes/${cliente.idcliente}`, {
        method: 'DELETE',
        headers: { Accept: 'application/json' },
      });
      const data = await res.json();

      if (res.ok) {
        avisar(data.message || 'Cliente eliminado.');
        setClientes((prev) => prev.filter((item) => item.idcliente !== cliente.idcliente));
      } else {
        alertaError('No se pudo eliminar', data.message);
      }
    } catch (error) {
      console.error('Error al eliminar cliente:', error);
      alertaError('Sin conexión', 'Error de conexión al intentar eliminar.');
    }
  };

  const filtrados = clientes.filter((c) => {
    const q = busqueda.toLowerCase();
    const coincideTexto =
      c.nombres?.toLowerCase().includes(q) ||
      c.usuario_login?.toLowerCase().includes(q) ||
      c.correo?.toLowerCase().includes(q) ||
      c.dni?.toLowerCase().includes(q);
    const estadoTexto = Number(c.estadocliente) === 1 ? 'Activo' : 'Inactivo';
    const coincideEstado = filtroEstado === 'Todos' || estadoTexto === filtroEstado;
    return coincideTexto && coincideEstado;
  });

  const ordenados = [...filtrados].sort((a, b) => {
    if (orden === 'antiguos') return (a.fechasistema || '').localeCompare(b.fechasistema || '');
    if (orden === 'az') return (a.nombres || '').localeCompare(b.nombres || '');
    if (orden === 'za') return (b.nombres || '').localeCompare(a.nombres || '');
    return (b.fechasistema || '').localeCompare(a.fechasistema || '');
  });

  const totalPaginas = Math.max(1, Math.ceil(ordenados.length / POR_PAGINA));
  const paginaActual = Math.min(pagina, totalPaginas);
  const desde = (paginaActual - 1) * POR_PAGINA;
  const visibles = ordenados.slice(desde, desde + POR_PAGINA);

  return (
    <>
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-3">
        <div>
          <h1 className="h3 fw-bold mb-1">Gestión de Clientes 👥</h1>
          <p className="text-muted small mb-0">
            Administración centralizada de usuarios registrados, roles y credenciales de acceso.
          </p>
        </div>
        <button
          type="button"
          className="btn btn-brand fw-semibold px-4"
          onClick={abrirNuevo}
        >
          + Nuevo Cliente
        </button>
      </div>

      <div className="row g-2 mb-4">
        <div className="col-md-6">
          <input
            className="form-control"
            placeholder="🔍 Buscar cliente por nombre, usuario, correo o DNI..."
            value={busqueda}
            onChange={(e) => {
              setBusqueda(e.target.value);
              setPagina(1);
            }}
          />
        </div>
        <div className="col-6 col-md-3">
          <select
            className="form-select fw-semibold"
            aria-label="Estado"
            value={filtroEstado}
            onChange={(e) => {
              setFiltroEstado(e.target.value);
              setPagina(1);
            }}
          >
            <option value="Todos">Estado: Todos</option>
            <option value="Activo">Activo</option>
            <option value="Inactivo">Inactivo</option>
          </select>
        </div>
        <div className="col-6 col-md-3">
          <select
            className="form-select fw-semibold"
            aria-label="Ordenar"
            value={orden}
            onChange={(e) => setOrden(e.target.value)}
          >
            <option value="recientes">Ordenar: Más recientes</option>
            <option value="antiguos">Más antiguos</option>
            <option value="az">A - Z</option>
            <option value="za">Z - A</option>
          </select>
        </div>
      </div>

      {cargando ? (
        <div className="card-brasa p-4 text-center text-muted">
          Cargando clientes desde MySQL...
        </div>
      ) : visibles.length === 0 ? (
        <div className="card-brasa p-4 text-center text-muted">
          No se encontraron clientes registrados.
        </div>
      ) : (
        visibles.map((c) => (
          <div key={c.idcliente} className="card-brasa mb-3">
            <div className="d-flex flex-wrap align-items-center gap-3 px-3 py-2 bg-light border-bottom rounded-top-4">
              <span className="avatar">{iniciales(c.nombres)}</span>
              <strong>{c.nombres}</strong>
              <span className="small text-muted">
                Usuario: <strong className="text-dark">@{limpiarArroba(c.usuario_login) || 'sin_usuario'}</strong>
              </span>
              <span className="small text-muted">DNI: <strong className="text-dark">{c.dni}</strong></span>
              {Number(c.estadocliente) === 1 ? (
                <span className="badge rounded-pill badge-abierto px-3 py-2 ms-auto">● Activo</span>
              ) : (
                <span className="badge rounded-pill badge-gris px-3 py-2 ms-auto">● Inactivo</span>
              )}
            </div>
            <div className="p-3">
              <div className="row g-3 small">
                <div className="col-md-4">
                  <span className="text-muted d-block">Correo Electrónico:</span>
                  <strong>{c.correo}</strong>
                  <span className="text-muted d-block mt-1">Teléfono: <strong className="text-dark">{c.telefono}</strong></span>
                </div>
                <div className="col-md-5">
                  <span className="text-muted d-block">Ubicación / Dirección:</span>
                  <strong>{c.direccion || 'Sin datos'}</strong>
                </div>
                <div className="col-md-3">
                  <span className="text-muted d-block">Inasistencias seguidas:</span>
                  <strong className={Number(c.faltasseguidas) >= 2 ? 'text-danger' : ''}>
                    {c.faltasseguidas ?? 0} de 3
                  </strong>
                  <span className="text-muted d-block mt-1">Registrado: {c.fechasistema}</span>
                </div>
              </div>
              <div className="d-flex gap-2 mt-3">
                <button
                  type="button"
                  className="btn btn-sm btn-light border fw-semibold px-3"
                  onClick={() => abrirEditar(c)}
                >
                  Editar Usuario
                </button>
                <button
                  type="button"
                  className="btn btn-sm btn-eliminar fw-semibold px-3"
                  onClick={() => eliminar(c)}
                >
                  Eliminar
                </button>
              </div>
            </div>
          </div>
        ))
      )}

      <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mt-4">
        <span className="small text-muted fw-semibold">
          Mostrando {ordenados.length === 0 ? 0 : desde + 1} - {desde + visibles.length} de {ordenados.length} clientes registrados
        </span>
        <div className="d-flex gap-2">
          <button
            type="button"
            className="btn btn-sm btn-light border"
            disabled={paginaActual === 1}
            onClick={() => setPagina(paginaActual - 1)}
          >
            ◀
          </button>
          {Array.from({ length: totalPaginas }, (_, i) => i + 1).map((n) => (
            <button
              key={n}
              type="button"
              className={`btn btn-sm ${n === paginaActual ? 'btn-brand' : 'btn-light border'}`}
              onClick={() => setPagina(n)}
            >
              {n}
            </button>
          ))}
          <button
            type="button"
            className="btn btn-sm btn-light border"
            disabled={paginaActual === totalPaginas}
            onClick={() => setPagina(paginaActual + 1)}
          >
            ▶
          </button>
        </div>
      </div>

      <Modal show={formulario !== null} onHide={() => setFormulario(null)} centered>
        <Modal.Header closeButton>
          <Modal.Title className="h5 fw-bold">
            {esNuevo ? 'Nuevo Cliente' : 'Editar Usuario'}
          </Modal.Title>
        </Modal.Header>
        <form className="form-brasa" onSubmit={guardar}>
          <Modal.Body>
            {errorForm && (
              <div className="alert alert-danger py-2 small">{errorForm}</div>
            )}
            <div className="mb-3">
              <label htmlFor="cli-nombre" className="form-label">Nombre completo</label>
              <input
                id="cli-nombre"
                className="form-control"
                value={nombres}
                onChange={(e) => setNombres(e.target.value)}
                required
                minLength={3}
              />
            </div>
            <div className="row g-3 mb-3">
              <div className="col-md-6">
                <label htmlFor="cli-dni" className="form-label">DNI (8 dígitos)</label>
                <input
                  id="cli-dni"
                  className="form-control"
                  maxLength={8}
                  value={dni}
                  onChange={(e) => setDni(e.target.value)}
                  required
                />
              </div>
              <div className="col-md-6">
                <label htmlFor="cli-telefono" className="form-label">Teléfono</label>
                <input
                  id="cli-telefono"
                  className="form-control"
                  value={telefono}
                  onChange={(e) => setTelefono(e.target.value)}
                  required
                />
              </div>
            </div>
            <div className="row g-3 mb-3">
              <div className="col-md-6">
                <label htmlFor="cli-usuario" className="form-label">Usuario</label>
                <input
                  id="cli-usuario"
                  className="form-control"
                  placeholder="Ej. jperez2026"
                  value={usuarioLogin}
                  onChange={(e) => setUsuarioLogin(e.target.value)}
                  required
                />
              </div>
              <div className="col-md-6">
                <label htmlFor="cli-estado" className="form-label">Estado</label>
                <select
                  id="cli-estado"
                  className="form-select"
                  value={estadocliente}
                  onChange={(e) => setEstadocliente(Number(e.target.value))}
                >
                  <option value={1}>Activo</option>
                  <option value={0}>Inactivo</option>
                </select>
                {!esNuevo && Number(formulario?.estadocliente) === 0 && (
                  <small className="text-muted">Al activarlo se reinician sus inasistencias.</small>
                )}
              </div>
            </div>
            <div className="mb-3">
              <label htmlFor="cli-correo" className="form-label">Correo electrónico</label>
              <input
                id="cli-correo"
                type="email"
                className="form-control"
                value={correo}
                onChange={(e) => setCorreo(e.target.value)}
                required
              />
            </div>
            <div className="mb-3">
              <label htmlFor="cli-direccion" className="form-label">Ubicación / Dirección (opcional)</label>
              <input
                id="cli-direccion"
                className="form-control"
                placeholder="Si se deja vacío se guarda como &quot;Sin datos&quot;"
                value={direccion}
                onChange={(e) => setDireccion(e.target.value)}
              />
            </div>
            <div>
              <label htmlFor="cli-clave" className="form-label">{esNuevo ? 'Contraseña' : 'Nueva contraseña'}</label>
              <input
                id="cli-clave"
                type="password"
                className="form-control"
                placeholder={esNuevo ? 'Mínimo 6 caracteres' : 'Dejar vacío para no cambiarla'}
                value={clave}
                onChange={(e) => setClave(e.target.value)}
                required={esNuevo}
                minLength={6}
              />
            </div>
          </Modal.Body>
          <Modal.Footer>
            <button
              type="button"
              className="btn btn-light border"
              onClick={() => setFormulario(null)}
            >
              Cancelar
            </button>
            <button type="submit" className="btn btn-brand" disabled={guardando}>
              {guardando ? 'Guardando...' : esNuevo ? 'Registrar cliente' : 'Confirmar cambios'}
            </button>
          </Modal.Footer>
        </form>
      </Modal>
    </>
  );
}

export default GestionClientes;