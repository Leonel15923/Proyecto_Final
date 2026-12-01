import React from 'react';

const ETIQUETAS = {
  disponible: ['badge-abierto', 'Disponible'],
  seleccionada: ['badge-seleccionada', 'Seleccionada'],
  reservada: ['badge-cerrado', 'Reservada'],
  bloqueada: ['badge-gris', 'No disponible este día'],
  mantenimiento: ['badge-gris', 'En mantenimiento'],
};

function Mesacard({ mesa, estado, alElegir }) {
  const sePuedeElegir = estado === 'disponible' || estado === 'seleccionada';
  const [claseBadge, texto] = ETIQUETAS[estado];

  return (
    <div className={`card-brasa mesa-card h-100 p-4 d-flex flex-column ${sePuedeElegir ? estado : 'reservada'}`}>
      <span className={`badge rounded-pill align-self-start mb-3 px-3 py-2 ${claseBadge}`}>{texto}</span>

      <h3 className="h5 fw-bold mb-2">Mesa #{mesa.numero} - Salón Principal</h3>
      <p className="small fw-semibold text-muted mb-4">
        Mesa {mesa.tipo} · Hasta {mesa.capacidad} personas
      </p>

      <div className="mt-auto text-end">
        {sePuedeElegir ? (
          <button
            type="button"
            className={`btn px-4 py-2 fw-semibold ${estado === 'seleccionada' ? 'btn-brand' : 'btn-brasa-dark'}`}
            onClick={() => alElegir(mesa.idmesa)}
          >
            {estado === 'seleccionada' ? 'Seleccionada' : 'Elegir Mesa'}
          </button>
        ) : (
          <button type="button" className="btn btn-secondary px-4 py-2 fw-semibold" disabled>No disp.</button>
        )}
      </div>
    </div>
  );
}

export default Mesacard;
