import { API_URL, IMG_URL } from '../config';

export const IMAGEN_POR_DEFECTO = 'pollo_entero.png';

export const rutaImagen = (nombre) => `${IMG_URL}/${nombre || IMAGEN_POR_DEFECTO}`;

export const cargarPlatos = async () => {
  const res = await fetch(`${API_URL}/listarplatos`);
  return res.json();
};

export const descuento = (plato) => {
  const antes = Number(plato.precio_anterior);
  const ahora = Number(plato.precio);
  if (!antes || antes <= ahora) return 0;
  return Math.round(((antes - ahora) / antes) * 100);
};

export const disponible = (plato) => Number(plato.estadoplato) === 1;

export const platosEnOferta = (platos) =>
  platos.filter((p) => descuento(p) > 0).sort((a, b) => descuento(b) - descuento(a));
