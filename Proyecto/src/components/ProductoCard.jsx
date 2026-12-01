import React from 'react';
import { useCart } from '../context/CartContext';
import { soles } from '../utils/formato';
import { rutaImagen, descuento, disponible, IMAGEN_POR_DEFECTO } from '../utils/carta';

// Tarjeta de un plato de la BD (idplato, nombreplato, descripcion, precio, precio_anterior, imagen, estadoplato)
function ProductoCard({ producto }) {
  const { agregar } = useCart();
  const porcentaje = descuento(producto);
  const hayStock = disponible(producto);
  const ahorro = Number(producto.precio_anterior) - Number(producto.precio);

  return (
    // Agotado: se ve en gris y no se puede pedir
    <div className={`card-brasa h-100 d-flex overflow-hidden ${hayStock ? '' : 'opacity-50'}`}>
      <div className="producto-imagen position-relative flex-shrink-0">
        {porcentaje > 0 && (
          <span className="badge-descuento position-absolute top-0 start-0 m-2">-{porcentaje}%</span>
        )}
        <img
          src={rutaImagen(producto.imagen)}
          alt={producto.nombreplato}
          className="img-foto h-100 rounded-0"
          onError={(e) => { e.currentTarget.src = rutaImagen(IMAGEN_POR_DEFECTO); }}
        />
      </div>

      <div className="p-3 d-flex flex-column flex-grow-1">
        <h6 className="fw-bold mb-1">{producto.nombreplato}</h6>
        <p className="text-muted small mb-1">{producto.descripcion}</p>
        {porcentaje > 0 && (
          <p className="text-muted mb-0" style={{ fontSize: '0.72rem' }}>¡Ahorras {soles(ahorro)} en esta promo!</p>
        )}

        <div className="d-flex justify-content-between align-items-end gap-2 mt-auto pt-3">
          <div>
            <span className="precio fs-5">{soles(producto.precio)}</span>
            {porcentaje > 0 && <span className="precio-anterior ms-2">{soles(producto.precio_anterior)}</span>}
          </div>
          {hayStock ? (
            <button type="button" className="btn btn-brasa-dark btn-sm px-3 fw-semibold text-nowrap" onClick={() => agregar(producto)}>
              + Pedir
            </button>
          ) : (
            <button type="button" className="btn btn-secondary btn-sm px-3 fw-semibold text-nowrap" disabled>
              Agotado
            </button>
          )}
        </div>
      </div>
    </div>
  );
}

export default ProductoCard;
