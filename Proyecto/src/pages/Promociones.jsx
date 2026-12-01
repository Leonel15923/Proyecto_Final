import React, { useEffect, useState } from 'react';
import ProductoCard from '../components/ProductoCard';
import { useCart } from '../context/CartContext';
import { soles } from '../utils/formato';
import { cargarPlatos, platosEnOferta, disponible, descuento, rutaImagen } from '../utils/carta';

function Promociones() {
  const { agregar } = useCart();
  const [ofertas, setOfertas] = useState([]);
  const [cargando, setCargando] = useState(true);

  useEffect(() => {
    cargarPlatos()
      .then((platos) => setOfertas(platosEnOferta(platos)))
      .catch(() => setOfertas([]))
      .finally(() => setCargando(false));
  }, []);

  const destacada = ofertas.find(disponible);
  const resto = ofertas.filter((p) => p !== destacada);

  return (
    <div className="container py-5">
      <h1 className="h2 fw-bold mb-2">Promociones & Ofertas Exclusivas</h1>
      <p className="text-muted mb-4">Aprovecha nuestros combos familiares y descuentos especiales por pedidos web.</p>

      {cargando && <div className="card-brasa p-4 text-center text-muted">Cargando promociones...</div>}
      {!cargando && ofertas.length === 0 && (
        <div className="card-brasa p-4 text-center text-muted">Por ahora no hay promociones. ¡Vuelve pronto!</div>
      )}

      {destacada && (
        <section className="hero-brasa p-4 p-md-5 mb-5">
          <div className="row align-items-center g-4">
            <div className="col-lg-6">
              <span className="badge-oferta d-inline-block mb-3">🔥 OFERTA DEL DÍA (-{descuento(destacada)}%)</span>
              <h2 className="h3 fw-bold mb-3">{destacada.nombreplato}</h2>
              <p className="small text-white-50 mb-4">{destacada.descripcion}</p>
              <div className="d-flex flex-wrap align-items-center gap-3">
                <span className="fs-3 fw-bold text-amarillo">{soles(destacada.precio)}</span>
                <span className="precio-anterior fs-6">{soles(destacada.precio_anterior)}</span>
                <button type="button" className="btn btn-brand fw-semibold px-4 py-2" onClick={() => agregar(destacada)}>
                  Pedir Combo 🔥
                </button>
              </div>
            </div>
            <div className="col-lg-6">
              <img src={rutaImagen(destacada.imagen)} alt={destacada.nombreplato} className="img-foto" style={{ height: 200 }} />
            </div>
          </div>
        </section>
      )}

      {resto.length > 0 && (
        <>
          <h2 className="h5 fw-bold mb-3">Combos y Descuentos Destacados</h2>
          <div className="row g-4">
            {resto.map((producto) => (
              <div className="col-md-6" key={producto.idplato}>
                <ProductoCard producto={producto} />
              </div>
            ))}
          </div>
        </>
      )}
    </div>
  );
}

export default Promociones;
