import Swal from 'sweetalert2';

const COLOR_PRINCIPAL = '#e4500e';
const COLOR_CANCELAR = '#6c757d';

export async function confirmar(titulo, texto, textoBoton = 'Sí, continuar') {
  const resultado = await Swal.fire({
    title: titulo,
    text: texto,
    icon: 'warning',
    showCancelButton: true,
    confirmButtonText: textoBoton,
    cancelButtonText: 'Cancelar',
    confirmButtonColor: COLOR_PRINCIPAL,
    cancelButtonColor: COLOR_CANCELAR,
    reverseButtons: true,
  });
  return resultado.isConfirmed;
}

export function exito(titulo, texto = '') {
  return Swal.fire({ title: titulo, text: texto, icon: 'success', confirmButtonColor: COLOR_PRINCIPAL });
}

export function error(titulo, texto = '') {
  return Swal.fire({ title: titulo, text: texto, icon: 'error', confirmButtonColor: COLOR_PRINCIPAL });
}
