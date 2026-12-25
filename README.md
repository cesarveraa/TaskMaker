# TaskMaker

App de tareas en Flutter con Firebase, hecha en equipo durante una semana de marzo de 2024 para la universidad.

<img src="docs/inicio.png" alt="Pantalla de bienvenida de TaskMaker" width="280">

## Qué hace

- Registro e inicio de sesión con correo, y perfil editable con foto.
- Tareas con nota, categoría (estudio, salud, casa, trabajo, viajes y otras) y fecha y hora de inicio y de fin.
- Marcar tareas como completadas, editarlas, borrarlas y buscarlas.
- Gráficos con el resumen de las tareas en el perfil.

## Tecnología

Flutter, Riverpod para el estado, Firebase (Authentication, Firestore y Storage) y gráficos de Syncfusion.

## Correrla

Necesita un proyecto propio de Firebase con Authentication (correo y contraseña), Firestore y Storage activados.

```bash
dart pub global activate flutterfire_cli
flutterfire configure      # genera lib/firebase_options.dart con tu proyecto
flutter pub get
flutter run
```

## Estado

Proyecto terminado como trabajo de la materia. Con Flutter 3.44 compila para web y abre la pantalla de bienvenida; el resto de las pantallas no se volvió a probar con esa versión.

La consulta de tareas lee la colección completa, así que para usarla con varias personas hay que filtrar por usuario y proteger la colección con reglas de Firestore.

## Equipo

| Integrante | Parte |
| --- | --- |
| Cesar Vera | Persistencia |
| Christian Mendoza | Clases |
| Ignacio Garcia | Diseño |
| Manuel Delgadillo | Diseño de interfaz |

## Contacto

Cesar Vera: [LinkedIn](https://www.linkedin.com/in/cesar-mateo-vera) o [cesar.vera.andrade@gmail.com](mailto:cesar.vera.andrade@gmail.com).
