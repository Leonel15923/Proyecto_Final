import React, { useState } from 'react';
import { Modal } from 'react-bootstrap';
import Imagen from './Imagen';
import { soles } from '../utils/formato';

const METODOS = ['Yape', 'Plin', 'Tarjeta'];
const ICONOS = { Yape: '', Plin: '', Tarjeta: '' };
const NUMERO_YAPE = '987 654 321';

// ¿La fecha "MM/AA" es válida y no está vencida?
const fechaVigente = (texto) => {
  if (!/^\d{2}\/\d{2}$/.test(texto)) return false;
  const mes = Number(texto.slice(0, 2));
  const anio = 2000 + Number(texto.slice(3, 5));
  if (mes < 1 || mes > 12) return false;
  const hoy = new Date();
  return anio > hoy.getFullYear() || (anio === hoy.getFullYear() && mes >= hoy.getMonth() + 1);
};

function ModalPago({ show, total, detalle, procesando, alConfirmar, alCerrar }) {
  const [metodo, setMetodo] = useState('Yape');
  const [titular, setTitular] = useState('');
  const [numero, setNumero] = useState('');
  const [vence, setVence] = useState('');
  const [cvv, setCvv] = useState('');
  const [error, setError] = useState('');

  const limpiar = () => {
    setTitular('');
    setNumero('');
    setVence('');
    setCvv('');
    setError('');
  };

  const cerrar = () => {
    limpiar();
    alCerrar();
  };

  const confirmar = (e) => {
    e.preventDefault();

    if (metodo === 'Tarjeta') {
      const soloNumeros = numero.replace(/\s/g, '');
      if (titular.trim().length < 5) return setError('Escribe el nombre del titular como aparece en la tarjeta.');
      if (!/^\d{16}$/.test(soloNumeros)) return setError('El número de tarjeta debe tener 16 dígitos.');
      if (!fechaVigente(vence)) return setError('La fecha de vencimiento no es válida (MM/AA).');
      if (!/^\d{3}$/.test(cvv)) return setError('El CVV debe tener 3 dígitos.');
    }

    setError('');
    limpiar(); // los datos de la tarjeta se borran apenas se confirma
    alConfirmar(metodo);
  };

  return (
    <Modal show={show} onHide={cerrar} centered>
      <Modal.Header closeButton>
        <Modal.Title className="h5 fw-bold">💳 Pasarela de Pago</Modal.Title>
      </Modal.Header>
      <form className="form-brasa" onSubmit={confirmar}>
        <Modal.Body>
          <div className="border rounded-3 p-3 mb-3">
            <div className="d-flex justify-content-between align-items-center">
              <span className="fw-semibold">Total a pagar:</span>
              <span className="precio fs-4">{soles(total)}</span>
            </div>
            <span className="small text-muted">{detalle}</span>
          </div>

          <div className="d-flex gap-2 mb-3">
            {METODOS.map((m) => (
              <button
                key={m}
                type="button"
                className={`btn flex-fill fw-semibold ${metodo === m ? 'btn-brand' : 'btn-light border'}`}
                onClick={() => { setMetodo(m); setError(''); }}
              >
                {ICONOS[m]} {m}
              </button>
            ))}
          </div>

          {error && <div className="alert alert-danger py-2 small">{error}</div>}

          {metodo !== 'Tarjeta' ? (
            <div className="text-center">
              <Imagen archivo="qr_pago" alt={`QR de ${metodo}`} className="mx-auto mb-2" style={{ width: 180, height: 180 }} />
              <p className="fw-semibold mb-0">Brasa & Fuego S.A.C. · {NUMERO_YAPE}</p>
              <p className="small text-muted mb-0">Escanea el QR desde tu app de {metodo} y luego confirma el pago.</p>
            </div>
          ) : (
            <div className="row g-2">
              <div className="col-12">
                <label htmlFor="pago-titular" className="form-label">Titular</label>
                <input id="pago-titular" className="form-control" placeholder="Nombre como figura en la tarjeta"
                  value={titular} onChange={(e) => setTitular(e.target.value)} autoComplete="off" />
              </div>
              <div className="col-12">
                <label htmlFor="pago-numero" className="form-label">Número de tarjeta</label>
                <input id="pago-numero" className="form-control" placeholder="0000 0000 0000 0000" maxLength={19}
                  inputMode="numeric" value={numero} onChange={(e) => setNumero(e.target.value)} autoComplete="off" />
              </div>
              <div className="col-6">
                <label htmlFor="pago-vence" className="form-label">Vence (MM/AA)</label>
                <input id="pago-vence" className="form-control" placeholder="MM/AA" maxLength={5}
                  value={vence} onChange={(e) => setVence(e.target.value)} autoComplete="off" />
              </div>
              <div className="col-6">
                <label htmlFor="pago-cvv" className="form-label">CVV</label>
                <input id="pago-cvv" type="password" className="form-control" placeholder="123" maxLength={3}
                  inputMode="numeric" value={cvv} onChange={(e) => setCvv(e.target.value)} autoComplete="off" />
              </div>
            </div>
          )}
        </Modal.Body>
        <Modal.Footer>
          <button type="button" className="btn btn-light border" onClick={cerrar}>Cancelar</button>
          <button type="submit" className="btn btn-brand fw-semibold" disabled={procesando}>
            {procesando ? 'Procesando...' : `Confirmar pago ${soles(total)}`}
          </button>
        </Modal.Footer>
      </form>
    </Modal>
  );
}

export default ModalPago;
