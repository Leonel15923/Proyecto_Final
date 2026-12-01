import React, { createContext, useContext, useEffect, useState } from 'react';
import { leer, guardar } from '../utils/almacenamiento';
import { API_URL } from '../config';

const CLAVE_SESION = 'bf_sesion';
const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [usuario, setUsuario] = useState(() => {
    const guardado = leer(CLAVE_SESION, null);
    if (guardado && guardado.rol !== 'invitado' && !guardado.id) return null;
    return guardado;
  });

  useEffect(() => {
    guardar(CLAVE_SESION, usuario);
  }, [usuario]);
  const login = async (identificador, password) => {
    try {
      const res = await fetch(`${API_URL}/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify({ usuario: identificador.trim(), clave: password }),
      });
      const data = await res.json();

      if (!res.ok) {
        return { ok: false, error: data.message || 'No se pudo iniciar sesión.' };
      }

      setUsuario(data.usuario);
      return { ok: true, usuario: data.usuario };
    } catch (e) {
      return { ok: false, error: 'No se pudo conectar con el servidor. Revisa que Apache y MySQL estén encendidos.' };
    }
  };

  const entrarComoInvitado = () => {
    const invitado = { nombre: 'Invitado', rol: 'invitado' };
    setUsuario(invitado);
    return invitado;
  };

  const logout = () => setUsuario(null);

  return (
    <AuthContext.Provider value={{ usuario, login, entrarComoInvitado, logout }}>
      {children}
    </AuthContext.Provider>
  );
}

export const useAuth = () => useContext(AuthContext);
