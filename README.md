# TaskMaker

App para organizar las tareas del día: qué hay que hacer, qué ya se empezó y qué está terminado. Incluye la app para Android, el servidor y la base de datos.

<p>
  <img src="docs/inicio.webp" width="24%" alt="Mis tareas, con la semana arriba y los paneles de pendientes y en progreso">
  <img src="docs/nueva.webp" width="24%" alt="Formulario de una tarea, con las nueve categorías">
  <img src="docs/detalle.webp" width="24%" alt="Una tarea abierta, con su nota y cómo va">
  <img src="docs/perfil.webp" width="24%" alt="Perfil con los gráficos de las tareas">
</p>

## Qué hace

- Separa las tareas en pendientes, en progreso y completadas, y marca las que vencieron.
- Muestra la semana con los días que tienen algo por hacer. Al tocar un día quedan solo sus tareas.
- Guarda de cada tarea el nombre, una nota, la categoría, y el día y la hora de inicio y de fin.
- Busca por nombre, nota o categoría, sin fijarse en los acentos.
- Pide confirmación antes de borrar y permite deshacer.
- Tiene un perfil con foto, portada y gráficos: cómo van las tareas, por categoría, por día y cuánto duran en promedio.
- Con el servidor, cada persona tiene su cuenta y ve sus tareas en cualquier teléfono. Sin internet se pueden mirar las últimas que se cargaron.

## Cómo correrla

Hace falta [Flutter](https://docs.flutter.dev/get-started/install). Así funciona sin cuenta y guarda todo en el teléfono:

```bash
git clone https://github.com/cesarveraa/TaskMaker.git
cd TaskMaker
flutter run
```

Con cuentas hace falta además [Docker](https://docs.docker.com/get-started/get-docker/):

```bash
docker compose up --build -d
flutter run --dart-define=SERVIDOR=http://10.0.2.2:8000
```

`10.0.2.2` es esta computadora vista desde el emulador de Android. En un teléfono de la misma red, enciende el servidor con `ESCUCHA=0.0.0.0 docker compose up --build -d` y usa la IP de la computadora.

Se crea una cuenta de ejemplo: `ana@example.com`, con la contraseña `Tareas2025`. Para abrir el servidor a otras personas hay que usar `EJEMPLOS=0` y HTTPS.

## Versión web

Se puede probar en [cesarveraa.github.io/TaskMaker](https://cesarveraa.github.io/TaskMaker/), sin cuenta. Las tareas se quedan en ese navegador.

## Cómo está hecha

| Parte | Qué hay |
| --- | --- |
| [`lib/`](lib) | La app, en Flutter con Riverpod. Usa el servidor ([`servidor.dart`](lib/servidor.dart)) o el propio teléfono ([`telefono.dart`](lib/telefono.dart)) |
| [`lib/pantallas/`](lib/pantallas) | Una pantalla por archivo |
| [`servidor/`](servidor) | La API, en Python con FastAPI, y la base de datos SQLite |
| [`datos/ejemplos.json`](datos/ejemplos.json) | Las tareas de ejemplo |

Los cambios se ven enseguida. Si el servidor no los pudo guardar, la tarea vuelve a como estaba y la app lo avisa. Las contraseñas se guardan cifradas con scrypt y a las fotos se les quitan los datos de ubicación.

## Pruebas

```bash
flutter test
```

```bash
cd servidor
pip install -r requirements-pruebas.txt
pytest
```

En GitHub se corren además una prueba en Chrome y la app contra el servidor encendido con Docker.

## Límites

- No avisa con notificaciones cuando una tarea está por vencer.
- Sin internet se pueden ver las tareas de la cuenta, pero no cambiarlas.
- No confirma el correo ni permite recuperar la contraseña.
- No tiene tareas repetidas ni compartidas.
- Se probó en un emulador de Android. Falta probarla en un teléfono.

## Equipo

La primera versión la hicimos en una semana de marzo de 2024, para la universidad:

| Quién | Parte |
| --- | --- |
| Cesar Vera | Persistencia |
| Christian Mendoza | Clases |
| Ignacio Garcia | Diseño |
| Manuel Delgadillo | Diseño de interfaz |

La versión de 2026 es de Cesar Vera: conserva el diseño y agrega el servidor propio, el uso sin cuenta, la semana y las pruebas.

Letra: [Dekko](https://fonts.google.com/specimen/Dekko), con licencia OFL.

## Contacto

Cesar Vera: [LinkedIn](https://www.linkedin.com/in/cesar-mateo-vera) o [cesar.vera.andrade@gmail.com](mailto:cesar.vera.andrade@gmail.com).
