export const HORAS = ['12:00', '13:00', '14:00', '15:00', '16:00', '17:00', '18:00', '19:00', '20:00', '21:00'];
export const METODOS_TELEFONO = ['Yape', 'Plin'];

export const montoAdelanto = (tarifas, tipomesa, personas) => {
  let elegida = null;
  for (const t of tarifas) {
    if (t.tipomesa === tipomesa && t.personasmax >= personas) {
      if (!elegida || t.personasmax < elegida.personasmax) elegida = t;
    }
  }
  return elegida ? Number(elegida.monto) : null;
};

export const minimoPersonas = (tarifas, tipomesa) => {
  if (tipomesa !== 'familiar') return 1;
  let maximoNormal = 0;
  for (const t of tarifas) {
    if (t.tipomesa === 'normal' && t.personasmax > maximoNormal) maximoNormal = t.personasmax;
  }
  return maximoNormal + 1;
};

export const rangosTarifa = (tarifas, tipomesa) => {
  const delTipo = tarifas
    .filter((t) => t.tipomesa === tipomesa)
    .sort((a, b) => a.personasmax - b.personasmax);

  const rangos = [];
  let desde = minimoPersonas(tarifas, tipomesa);
  for (const t of delTipo) {
    const hasta = t.personasmax;
    let texto = `${desde} - ${hasta} personas`;
    if (desde === hasta) texto = hasta === 1 ? '1 persona' : `${hasta} personas`;
    rangos.push({ idtarifa: t.idtarifa, desde, hasta, monto: Number(t.monto), texto });
    desde = hasta + 1;
  }
  return rangos;
};

export const opcionesPersonas = (tarifas, mesa) =>
  rangosTarifa(tarifas, mesa.tipo).filter((r) => r.hasta <= mesa.capacidad);
