import React, { useState } from 'react';
import { Modal } from 'react-bootstrap';
import { useAuth } from '../../context/AuthContext';
import { API_URL } from '../../config';

function ModalContrasena({ show, titulo, children, alConfirmar, alCerrar }) {
  const { usuario } = useAuth();
  const [error, setError] = useState('');
  const [verificando, setVerificando] = useState(false);

  const confirmar = async (e) => {
    e.preventDefault();
    const clave = e.target.clave.value;
    setVerificando(true);

    try {
      const res = await fetch(`${API_URL}/verificar-clave`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify({ idtrabajador: usuario.id, clave }),
      });

      if (res.ok) {
        setError('');
        alConfirmar();
      } else {
        setError('Contraseña incorrecta.');
      }
    } catch (err) {
      setError('No se pudo conectar con el servidor.');
    } finally {
      setVerificando(false);
    }
  };

  const cerrar = () => {
    setError('');
    alCerrar();
  };

  return (
    <Modal show={show} onHide={cerrar} centered>
      <Modal.Header closeButton>
        <Modal.Title className="h5 fw-bold">{titulo}</Modal.Title>
      </Modal.Header>
      <Modal.Body>
        {children}
        <form className="form-brasa" onSubmit={confirmar}>
          <label htmlFor="clave-confirmar" className="form-label">Ingresa tu contraseña para continuar</label>
          <input id="clave-confirmar" name="clave" type="password" className="form-control" required autoFocus />
          {error && <p className="small text-danger mt-1 mb-0">{error}</p>}
          <div className="d-flex justify-content-end gap-2 mt-3">
            <button type="button" className="btn btn-light border" onClick={cerrar}>Cancelar</button>
            <button type="submit" className="btn btn-brand" disabled={verificando}>
              {verificando ? 'Verificando...' : 'Continuar'}
            </button>
          </div>
        </form>
      </Modal.Body>
    </Modal>
  );
}

export default ModalContrasena;
