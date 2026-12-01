import React, { useEffect, useState } from 'react';
import { useOutletContext } from 'react-router-dom';
import { Modal } from 'react-bootstrap';
import { categorias } from '../../data/productos';
import { soles } from '../../utils/formato';
import { API_URL, IMG_URL } from '../../config';
import { confirmar, error as alertaError } from '../../utils/alertas';

const POR_PAGINA = 10;
const IMAGEN_POR_DEFECTO = 'pollo_entero.png';

const rutaImagen = (nombre) => `${IMG_URL}/${nombre || IMAGEN_POR_DEFECTO}`;

const nombreArchivoValido = (nombre) => /^[A-Za-z0-9_-]+\.(png|jpg|jpeg)$/i.test(nombre);

function GestionProductos() {
  const avisar = useOutletContext();
  const [productos, setProductos] = useState([]);
  const [cargando, setCargando] = useState(true);
  const [pagina, setPagina] = useState(1);

  const [busqueda, setBusqueda] = useState('');
  const [filtroCategoria, setFiltroCategoria] = useState('Todos');
  const [filtroEstado, setFiltroEstado] = useState('Todos');

  const [formulario, setFormulario] = useState(null);
  const [nombreplato, setNombreplato] = useState('');
  const [descripcion, setDescripcion] = useState('');
  const [categoria, setCategoria] = useState(categorias[0].nombre);
  const [precio, setPrecio] = useState('');
  const [precioAnterior, setPrecioAnterior] = useState('');
  const [estadoplato, setEstadoplato] = useState(1);
  const [imagenActual, setImagenActual] = useState(IMAGEN_POR_DEFECTO);
  const [archivo, setArchivo] = useState(null);
  const [vistaPrevia, setVistaPrevia] = useState('');
  const [errorForm, setErrorForm] = useState('');
  const [guardando, setGuardando] = useState(false);

  const esNuevo = formulario === 'nuevo';

  // 1. READ
  const cargarProductos = async () => {
    try {
      setCargando(true);
      const res = await fetch(`${API_URL}/listarplatos`);
      const data = await res.json();
      setProductos(Array.isArray(data) ? data : []);
    } catch (err) {
      console.error('Error al cargar productos:', err);
      alertaError('Sin conexión', 'No se pudo conectar con Laravel. Revisa que Apache y MySQL estén encendidos.');
    } finally {
      setCargando(false);
    }
  };

  useEffect(() => {
    cargarProductos();
  }, []);

  const limpiarImagen = () => {
    setArchivo(null);
    setVistaPrevia('');
  };

  const abrirNuevo = () => {
    setNombreplato('');
    setDescripcion('');
    setCategoria(categorias[0].nombre);
    setPrecio('');
    setPrecioAnterior('');
    setEstadoplato(1);
    setImagenActual(IMAGEN_POR_DEFECTO);
    limpiarImagen();
    setErrorForm('');
    setFormulario('nuevo');
  };

  const abrirEditar = (p) => {
    setNombreplato(p.nombreplato || '');
    setDescripcion(p.descripcion || '');
    setCategoria(p.categoria || categorias[0].nombre);
    setPrecio(p.precio ?? '');
    setPrecioAnterior(p.precio_anterior ?? '');
    setEstadoplato(Number(p.estadoplato));
    setImagenActual(p.imagen || IMAGEN_POR_DEFECTO);
    limpiarImagen();
    setErrorForm('');
    setFormulario(p);
  };

  const elegirImagen = (e) => {
    const elegido = e.target.files[0];
    setErrorForm('');
    if (!elegido) {
      limpiarImagen();
      return;
    }

    if (!nombreArchivoValido(elegido.name)) {
      setErrorForm('El nombre del archivo solo puede tener letras, números, - y _ (sin espacios ni tildes). Renómbralo y vuelve a elegirlo.');
      e.target.value = '';
      limpiarImagen();
      return;
    }

    const usadaPorOtro = productos.find((p) => p.imagen?.toLowerCase() === elegido.name.toLowerCase());
    if (usadaPorOtro) {
      setErrorForm(`Ya existe una imagen llamada "${elegido.name}" (la usa "${usadaPorOtro.nombreplato}"). Cambia el nombre del archivo.`);
      e.target.value = '';
      limpiarImagen();
      return;
    }

    setArchivo(elegido);
    setVistaPrevia(URL.createObjectURL(elegido));
  };

  // 2 y 3. CREATE / UPDATE
  const guardar = async (e) => {
    e.preventDefault();
    setErrorForm('');

    const nombre = nombreplato.trim();
    const repetido = productos.find(
      (p) => p.nombreplato.toLowerCase() === nombre.toLowerCase() && (esNuevo || p.idplato !== formulario.idplato)
    );
    if (repetido) {
      setErrorForm('Ya existe un producto con ese nombre.');
      return;
    }

    setGuardando(true);
    try {
      const url = esNuevo ? `${API_URL}/platos` : `${API_URL}/platos/${formulario.idplato}`;

      const datos = new FormData();
      datos.append('nombreplato', nombre);
      datos.append('descripcion', descripcion);
      datos.append('categoria', categoria);
      datos.append('precio', precio);
      datos.append('precio_anterior', precioAnterior);
      datos.append('estadoplato', estadoplato);
      if (archivo) datos.append('imagen', archivo);

      const res = await fetch(url, {
        method: 'POST',
        headers: { Accept: 'application/json' },
        body: datos,
      });
      const data = await res.json();

      if (!res.ok) {
        setErrorForm(data.message || 'Ocurrió un error al guardar.');
        return;
      }

      avisar(esNuevo ? 'Producto registrado.' : 'Cambios guardados correctamente.');
      setFormulario(null);
      cargarProductos();
    } catch (err) {
      console.error('Error al guardar:', err);
      setErrorForm('Error de conexión con Laravel.');
    } finally {
      setGuardando(false);
    }
  };

  // 4. DELETE
  const eliminar = async (producto) => {
    const ok = await confirmar(`¿Eliminar "${producto.nombreplato}"?`, 'Se quitará de la carta permanentemente.', 'Sí, eliminar');
    if (!ok) return;

    try {
      const res = await fetch(`${API_URL}/platos/${producto.idplato}`, {
        method: 'DELETE',
        headers: { Accept: 'application/json' },
      });
      const data = await res.json();

      if (res.ok) {
        avisar(data.message || 'Producto eliminado.');
        setProductos((prev) => prev.filter((item) => item.idplato !== producto.idplato));
      } else {
        alertaError('No se pudo eliminar', data.message);
      }
    } catch (err) {
      console.error('Error al eliminar:', err);
      alertaError('Sin conexión', 'Error de conexión al intentar eliminar.');
    }
  };

  const filtrados = productos.filter((p) => {
    const q = busqueda.toLowerCase();
    const coincideTexto = p.nombreplato?.toLowerCase().includes(q) || String(p.idplato).includes(q);
    const coincideCategoria = filtroCategoria === 'Todos' || p.categoria === filtroCategoria;
    const estadoTexto = Number(p.estadoplato) === 1 ? 'Disponible' : 'Agotado';
    const coincideEstado = filtroEstado === 'Todos' || estadoTexto === filtroEstado;
    return coincideTexto && coincideCategoria && coincideEstado;
  });

  const totalPaginas = Math.max(1, Math.ceil(filtrados.length / POR_PAGINA));
  const paginaActual = Math.min(pagina, totalPaginas);
  const desde = (paginaActual - 1) * POR_PAGINA;
  const visibles = filtrados.slice(desde, desde + POR_PAGINA);

  const estiloMiniatura = { width: 48, height: 48, objectFit: 'cover', borderRadius: 8 };

  return (
    <>
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-3">
        <div>
          <h1 className="h3 fw-bold mb-1">Catálogo de Productos</h1>
          <p className="text-muted small mb-0">Precios, categorías, imágenes y disponibilidad de la carta.</p>
        </div>
        <button type="button" className="btn btn-brand fw-semibold px-4" onClick={abrirNuevo}>
          + Nuevo Producto
        </button>
      </div>

      <div className="row g-2 mb-4">
        <div className="col-md-6">
          <input className="form-control" placeholder="Buscar producto por nombre o código..." value={busqueda}
            onChange={(e) => { setBusqueda(e.target.value); setPagina(1); }} />
        </div>
        <div className="col-6 col-md-3">
          <select className="form-select fw-semibold" aria-label="Categoría" value={filtroCategoria}
            onChange={(e) => { setFiltroCategoria(e.target.value); setPagina(1); }}>
            <option value="Todos">Categoría: Todos</option>
            {categorias.map((c) => <option key={c.id} value={c.nombre}>{c.nombre}</option>)}
          </select>
        </div>
        <div className="col-6 col-md-3">
          <select className="form-select fw-semibold" aria-label="Estado" value={filtroEstado}
            onChange={(e) => { setFiltroEstado(e.target.value); setPagina(1); }}>
            <option value="Todos">Estado: Todos</option>
            <option value="Disponible">Disponible</option>
            <option value="Agotado">Agotado</option>
          </select>
        </div>
      </div>

      <div className="card-brasa table-responsive">
        <table className="table tabla-panel align-middle mb-0">
          <thead>
            <tr>
              <th>Img</th>
              <th>Nombre del Producto</th>
              <th>Categoría</th>
              <th>Precio</th>
              <th>Estado</th>
              <th>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              <tr><td colSpan="6" className="text-center py-4 text-muted">Cargando catálogo...</td></tr>
            ) : visibles.length === 0 ? (
              <tr><td colSpan="6" className="text-center py-4 text-muted">No se encontraron productos.</td></tr>
            ) : (
              visibles.map((p) => (
                <tr key={p.idplato}>
                  <td>
                    <img src={rutaImagen(p.imagen)} alt={p.nombreplato} style={estiloMiniatura}
                      onError={(e) => { e.currentTarget.src = rutaImagen(IMAGEN_POR_DEFECTO); }} />
                  </td>
                  <td className="fw-bold">{p.nombreplato}</td>
                  <td className="text-muted">{p.categoria}</td>
                  <td className="fw-bold text-nowrap">{soles(Number(p.precio))}</td>
                  <td>
                    {Number(p.estadoplato) === 0 ? (
                      <span className="badge rounded-pill badge-gris px-3 py-2">Agotado</span>
                    ) : (
                      <span className="badge rounded-pill badge-abierto px-3 py-2">Disponible</span>
                    )}
                  </td>
                  <td className="text-nowrap">
                    <button type="button" className="btn btn-sm btn-light border fw-semibold me-2" onClick={() => abrirEditar(p)}>
                      Editar
                    </button>
                    <button type="button" className="btn btn-sm btn-eliminar fw-semibold" onClick={() => eliminar(p)}>
                      Eliminar
                    </button>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mt-4">
        <span className="small text-muted fw-semibold">
          Mostrando {filtrados.length === 0 ? 0 : desde + 1} - {desde + visibles.length} de {filtrados.length} productos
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

      <Modal show={formulario !== null} onHide={() => setFormulario(null)} centered>
        <Modal.Header closeButton>
          <Modal.Title className="h5 fw-bold">{esNuevo ? 'Nuevo Producto' : 'Editar Producto'}</Modal.Title>
        </Modal.Header>
        <form className="form-brasa" onSubmit={guardar}>
          <Modal.Body>
            {errorForm && <div className="alert alert-danger py-2 small">{errorForm}</div>}

            <div className="d-flex align-items-center gap-3 mb-3">
              <img
                src={vistaPrevia || rutaImagen(imagenActual)}
                alt="Vista previa"
                onError={(e) => { e.currentTarget.src = rutaImagen(IMAGEN_POR_DEFECTO); }}
                style={{ width: 96, height: 96, objectFit: 'cover', borderRadius: 10 }}
              />
              <div className="flex-grow-1">
                <label htmlFor="pro-imagen" className="form-label">Imagen (.png o .jpg, máx. 4 MB)</label>
                <input id="pro-imagen" type="file" accept=".png,.jpg,.jpeg" className="form-control form-control-sm"
                  onChange={elegirImagen} />
                <small className="text-muted d-block">
                  {archivo ? `Nueva: ${archivo.name}` : `Actual: ${imagenActual}`}
                </small>
                <small className="text-muted">El nombre del archivo no puede repetirse con el de otro producto.</small>
              </div>
            </div>

            <div className="mb-3">
              <label htmlFor="pro-nombre" className="form-label">Nombre del producto</label>
              <input id="pro-nombre" className="form-control" maxLength={100} value={nombreplato}
                onChange={(e) => setNombreplato(e.target.value)} required />
            </div>
            <div className="mb-3">
              <label htmlFor="pro-descripcion" className="form-label">Descripción</label>
              <textarea id="pro-descripcion" rows={2} className="form-control" maxLength={255} value={descripcion}
                onChange={(e) => setDescripcion(e.target.value)} required />
            </div>
            <div className="row g-3">
              <div className="col-md-6">
                <label htmlFor="pro-categoria" className="form-label">Categoría</label>
                <select id="pro-categoria" className="form-select" value={categoria} onChange={(e) => setCategoria(e.target.value)}>
                  {categorias.map((c) => <option key={c.id} value={c.nombre}>{c.nombre}</option>)}
                </select>
              </div>
              <div className="col-md-6">
                <label htmlFor="pro-estado" className="form-label">Estado</label>
                <select id="pro-estado" className="form-select" value={estadoplato} onChange={(e) => setEstadoplato(Number(e.target.value))}>
                  <option value={1}>Disponible</option>
                  <option value={0}>Agotado</option>
                </select>
              </div>
              <div className="col-md-6">
                <label htmlFor="pro-precio" className="form-label">Precio (S/)</label>
                <input id="pro-precio" type="number" min="0" step="0.10" className="form-control" value={precio}
                  onChange={(e) => setPrecio(e.target.value)} required />
              </div>
              <div className="col-md-6">
                <label htmlFor="pro-anterior" className="form-label">Precio anterior (opcional)</label>
                <input id="pro-anterior" type="number" min="0" step="0.10" className="form-control" value={precioAnterior}
                  onChange={(e) => setPrecioAnterior(e.target.value)} />
              </div>
            </div>
          </Modal.Body>
          <Modal.Footer>
            <button type="button" className="btn btn-light border" onClick={() => setFormulario(null)}>Cancelar</button>
            <button type="submit" className="btn btn-brand" disabled={guardando}>
              {guardando ? 'Guardando...' : esNuevo ? 'Registrar producto' : 'Guardar cambios'}
            </button>
          </Modal.Footer>
        </form>
      </Modal>
    </>
  );
}

export default GestionProductos;
