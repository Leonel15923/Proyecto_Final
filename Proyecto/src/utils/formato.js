export const soles = (monto) =>
  `S/ ${Number(monto || 0).toLocaleString('es-PE', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;

export const fechaISO = (fecha = new Date()) => {
  const mes = String(fecha.getMonth() + 1).padStart(2, '0');
  const dia = String(fecha.getDate()).padStart(2, '0');
  return `${fecha.getFullYear()}-${mes}-${dia}`;
};

export const sumarDias = (texto, dias) => {
  const fecha = new Date(`${texto}T00:00:00`);
  fecha.setDate(fecha.getDate() + dias);
  return fechaISO(fecha);
};

export const fechaCorta = (texto) =>
  new Date(`${texto}T00:00:00`)
    .toLocaleDateString('es-PE', { weekday: 'short', day: '2-digit', month: 'short' })
    .replace(/\.$/, '');

export const hora = (texto) => (texto || '').slice(0, 5);
