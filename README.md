# Brasa & Fuego — Frontend

Página web de una pollería con dos partes:

- **Web pública:** inicio, promociones, carta, locales, reservas de mesa (con pago por adelantado) y pedidos para recoger.
- **Panel de administración:** clientes, trabajadores, productos, reservas y mesas, reportes de ventas y configuración.

Hecho con **React 19**, **React Router** y **Bootstrap / React-Bootstrap**. Los datos vienen de un backend en **Laravel** con **MySQL** (XAMPP).

---

## Requisitos

- [Node.js](https://nodejs.org) (incluye npm)
- [XAMPP](https://www.apachefriends.org) (Apache + MySQL + PHP 8.2 o superior)

## 1. Base de datos

1. Inicia **Apache** y **MySQL** en XAMPP.
2. En phpMyAdmin → **Importar** → `restaurant2_bd.sql`.
   El script crea la BD `restaurant2` con sus tablas y datos de prueba.

Cuentas de prueba:

| Rol | Usuario | Contraseña |
|---|---|---|
| Administrador | `admin` | `admin123` |
| Recepción | `recepcion` | `recepcion123` |
| Cliente | `cliente` | `cliente123` |

## 2. Backend (Laravel)

1. Copia la carpeta del backend **`restaurant2`** dentro de `C:\xampp\htdocs\`:
   ```
   C:\xampp\htdocs\restaurant2
   ```
   El front la busca en `http://localhost/restaurant2/public` (se cambia en `src/config.js`).
   La carpeta ya trae `vendor` (librerías de Laravel) y el archivo `.env`, así que no hay que instalar nada más.
2. Podrias revisar que en el `.env` que la conexión coincida con MySQL "restaurant2":
   ```
   DB_DATABASE=restaurant2
   DB_USERNAME=root
   DB_PASSWORD=
   ```
3. (OPCIONAL, leer por favor) Abre una terminal en `C:\xampp\htdocs\restaurant2` y guarda la configuración en caché, esto por cierto problema que se detalla más adelante:
   ## Problemas frecuentes

   **En el panel, Reservas & Mesas (o Reportes) muestra "Sin conexión" o tablas vacías de vez en cuando.**
   Pasa porque Apache de XAMPP en Windows atiende varias peticiones a la vez y Laravel a veces pierde la lectura del `.env` (intenta conectarse a otra base de datos). Esas pantallas hacen varias consultas al mismo tiempo, por eso el error aparece más ahí.
   **Solución:** en la carpeta del backend ejecutar
   ```
   C:\xampp\php\php.exe artisan config:cache
   ```
   Repetirlo **cada vez que se modifique el `.env`** o algo en `config/`.

   **La web no carga datos.** Verifica que Apache y MySQL estén encendidos en XAMPP y que la ruta del backend coincida con la de `src/config.js`.

4. Prueba que responda: http://localhost/restaurant2/public/api/sedes

## 3. Frontend (esta carpeta)

La carpeta `node_modules` no se sube al repositorio. Se genera sola con:

```
npm install
```

Luego, para iniciar la web:

```
npm start
```

Se abre en http://localhost:3000

---

## Extras

**Alertas — SweetAlert2.** Confirmaciones y mensajes de error con mejor diseño que las alertas del navegador. Están centralizadas en `src/utils/alertas.js`:
```js
if (await confirmar('¿Eliminar?', 'No se puede deshacer')) { ... }
```

**Gráfico de barras — Chart.js + react-chartjs-2** (en `src/pages/admin/Reportes.jsx`):
1. Se registran solo las piezas que se usan: `ChartJS.register(CategoryScale, LinearScale, BarElement, Tooltip, Legend)`.
2. Se arma un objeto `data` con `labels` (los días) y `datasets` (una serie por color: Salón y Web).
3. Se configura con `options` (leyenda, formato en soles, ejes) y se dibuja con `<Bar data={...} options={...} />`.
4. Los totales por día los calcula Laravel con SQL (`GROUP BY DATE(fecha)`).

---
