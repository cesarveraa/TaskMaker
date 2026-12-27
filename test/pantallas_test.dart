import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskmaker/estilo.dart';
import 'package:taskmaker/pantallas/renglon.dart';
import 'package:taskmaker/servicio.dart';
import 'package:taskmaker/tarea.dart';
import 'package:taskmaker/telefono.dart';

import 'comun.dart';

/// Como con servidor, pero en memoria.
class ConCuentas extends Telefono {
  ConCuentas(super.guardado, super.ejemplos, super.ahora);

  @override
  bool get conCuentas => true;

  bool caido = false;
  @override
  bool get atrasado => caido;

  final List<String> hechos = [];

  @override
  Future<Persona> registrar(String nombre, String correo, String clave) {
    hechos.add('$nombre|$correo|$clave');
    return empezar(nombre);
  }

  @override
  Future<Persona> entrar(String correo, String clave) {
    if (clave != 'Tareas2025') throw const Falla('El correo o la contraseña no son correctos.');
    return empezar('Ana');
  }

  @override
  Future<void> guardar(Tarea t) => caido ? throw const SinConexion() : super.guardar(t);

  @override
  Future<void> borrarTodo(String clave) {
    if (clave != 'Tareas2025') throw const Falla('Esa no es tu contraseña.');
    return super.borrarTodo(clave);
  }
}

Future<ConCuentas> _cuentas() async {
  SharedPreferences.setMockInitialValues({});
  return ConCuentas(await SharedPreferences.getInstance(), ejemplos, () => ahora);
}

Finder _casilla(String titulo) => find.descendant(
  of: find.ancestor(of: find.text(titulo), matching: find.byType(Renglon)),
  matching: find.byType(Checkbox),
);

void main() {
  setUpAll(letras);

  testWidgets('empezar, agregar una tarea, cambiarla, completarla y borrarla', (t) async {
    final s = await telefono();
    await t.abrir(s);
    await t.tocar('Empezar');
    await t.tocar(find.widgetWithText(FilledButton, 'Empezar'));
    expect(find.text('Escribe tu nombre.'), findsOne);
    await t.escribir('Nombre', 'Ana');
    await t.escribir('Apellido (opcional)', 'Rojas');
    await t.tocar(find.widgetWithText(FilledButton, 'Empezar'));
    expect(find.text('No hay tareas para hacer.'), findsOne);
    expect(find.text('No hay ninguna empezada.'), findsOne);

    await t.tocar(find.byTooltip('Agregar una tarea'));
    await t.tocar('Guardar');
    expect(find.text('Escribe qué hay que hacer.'), findsOne);
    await t.escribir('Nombre de la tarea', '  Leer el capítulo 3 ');
    await t.tocar('Personal');
    await t.escribir('Notas', 'Hasta la página 40');
    await t.tocar('Guardar');
    var guardada = (await s.tareas()).single;
    expect((guardada.titulo, guardada.nota, guardada.categoria), ('Leer el capítulo 3', 'Hasta la página 40', Categoria.personal));
    expect((guardada.inicio, guardada.fin), (DateTime(2026, 10, 14, 11), DateTime(2026, 10, 14, 12)));
    expect(find.text('Hoy, 11:00 a 12:00'), findsOne);

    await t.tocar('Leer el capítulo 3');
    expect(find.text('Hasta la página 40'), findsOne);
    await t.tocar(find.widgetWithText(ChoiceChip, 'En progreso'));
    await t.tocar('Editar');
    await t.escribir('Nombre de la tarea', 'Leer el capítulo 4');
    await t.tocar('Guardar');
    guardada = (await s.tareas()).single;
    expect((guardada.titulo, guardada.situacion, guardada.nota), ('Leer el capítulo 4', Situacion.progreso, 'Hasta la página 40'));
    await t.tapAt(const Offset(180, 20));
    await t.pumpAndSettle();

    await t.tocar(_casilla('Leer el capítulo 4'));
    expect((await s.tareas()).single.hecha, isTrue);
    await t.tocar('Deshacer');
    expect((await s.tareas()).single.situacion, Situacion.progreso);

    await t.longPress(find.text('Leer el capítulo 4'));
    await t.pumpAndSettle();
    await t.tocar('Cancelar');
    expect(await s.tareas(), hasLength(1));
    await t.tocar('Leer el capítulo 4');
    await t.tocar('Borrar');
    await t.tocar(find.widgetWithText(FilledButton, 'Borrar'));
    expect(await s.tareas(), isEmpty);
    expect(find.text('No hay tareas para hacer.'), findsOne);
    await t.tocar('Deshacer');
    expect((await s.tareas()).single.titulo, 'Leer el capítulo 4');
  });

  testWidgets('el formulario mueve el fin con el inicio, no deja terminar antes y avisa al salir', (t) async {
    final s = await telefono();
    await s.empezar('Ana');
    await t.abrir(s);
    await t.tocar(find.byTooltip('Agregar una tarea'));
    await t.escribir('Nombre de la tarea', 'Viaje');
    await t.tocar('Mié 14 oct 2026');
    await t.tocar('20');
    await t.tocar('ACEPTAR');
    expect(find.text('Mar 20 oct 2026'), findsExactly(2));
    expect(find.text('Dura 1 h.'), findsOne);
    await t.tocar(find.text('Mar 20 oct 2026').last);
    await t.tocar('19');
    await t.tocar('ACEPTAR');
    expect(find.text('Tiene que terminar después de empezar.'), findsOne);
    await t.tocar('Guardar');
    expect(await s.tareas(), isEmpty);
    await t.tocar(find.byType(BackButton));
    expect(find.text('¿Salir sin guardar?'), findsOne);
    await t.tocar('Cancelar');
    await t.tocar(find.byType(BackButton));
    await t.tocar('Salir');
    expect(find.text('Pendientes'), findsOne);
  });

  testWidgets('la semana filtra por día y se mueve', (t) async {
    final s = await telefono();
    await s.empezar('Ana');
    await s.guardar(tarea('a', titulo: 'De hoy'));
    await s.guardar(tarea('b', titulo: 'Del viernes', inicio: DateTime(2026, 10, 16, 9)));
    await s.guardar(tarea('c', titulo: 'Del otro lunes', inicio: DateTime(2026, 10, 19, 9)));
    await t.abrir(s);
    expect(find.text('Pendientes (3)'), findsOne);
    await t.tocar('16');
    expect(find.text('Del viernes'), findsOne);
    expect(find.text('De hoy'), findsNothing);
    expect(find.text('Viernes 16 de octubre'), findsOne);
    await t.tocar(find.byTooltip('Agregar una tarea'));
    expect(find.text('Vie 16 oct 2026'), findsExactly(2));
    expect(find.text('9:00'), findsOne);
    await t.tocar(find.byType(BackButton));
    await t.tocar(find.byTooltip('Semana siguiente'));
    await t.tocar('19');
    expect(find.text('Del otro lunes'), findsOne);
    await t.tocar('Ver todas');
    expect(find.text('Pendientes (3)'), findsOne);
    await t.tocar(find.byTooltip('Semana siguiente'));
    expect(find.text('Octubre y noviembre'), findsOne);
  });

  testWidgets('buscar, el perfil y empezar de nuevo', (t) async {
    final s = await telefono();
    await t.abrir(s);
    await t.tocar('Probar con tareas de ejemplo');
    await t.tocar(find.byTooltip('Buscar tareas'));
    await t.enterText(find.byType(TextField), 'fisica');
    await t.pumpAndSettle();
    expect(find.byType(Renglon), findsWidgets);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
    expect(find.text('No hay tareas así.'), findsOne);
    await t.tocar(find.byType(BackButton));

    await t.tocar('Perfil');
    expect(find.text('Ana Rojas'), findsOne);
    await t.tocar('Editar perfil');
    await t.escribir('Nombre', 'Ana R.');
    await t.escribir('Sobre ti', 'Me gusta el ajedrez');
    await t.tocar('Guardar');
    expect(find.text('Ana R.'), findsOne);
    expect(find.text('Me gusta el ajedrez'), findsOne);

    await t.tocar('Inicio');
    await t.tocar(find.byTooltip('Menú'));
    await t.tocar('Empezar de nuevo');
    await t.tocar('Borrar todo');
    expect(find.text('Bienvenido a TaskMaker'), findsOne);
    expect(await s.abrir(), isNull);
  });

  testWidgets('con cuentas: registrarse en dos pasos, entrar y borrar la cuenta', (t) async {
    final s = await _cuentas();
    await t.abrir(s);
    await t.tocar('Regístrate con tu correo');
    await t.escribir('Correo', 'ana');
    await t.escribir('Contraseña', 'corta');
    await t.escribir('Repite la contraseña', 'otra');
    await t.tocar('Siguiente');
    expect(find.textContaining('Escribe un correo'), findsOne);
    expect(find.textContaining('al menos 8'), findsOne);
    expect(find.text('Las contraseñas no son iguales.'), findsOne);
    await t.escribir('Correo', ' ana@example.com ');
    await t.escribir('Contraseña', 'Tareas2025');
    await t.escribir('Repite la contraseña', 'Tareas2025');
    await t.tocar('Siguiente');
    await t.escribir('Nombre', 'Ana');
    await t.tocar('Registrarme');
    expect(s.hechos, ['Ana|ana@example.com|Tareas2025']);

    await t.tocar('Perfil');
    await t.tocar('Editar perfil');
    await t.tocar('Borrar mi cuenta');
    await t.escribir('Tu contraseña', 'mala');
    await t.tocar('Borrar');
    expect(find.text('Esa no es tu contraseña.'), findsOne);
    await t.tocar('Borrar mi cuenta');
    await t.escribir('Tu contraseña', 'Tareas2025');
    await t.tocar('Borrar');

    await t.tocar('Iniciar sesión');
    await t.escribir('Correo', 'ana@example.com');
    await t.escribir('Contraseña', 'mala');
    await t.tocar('Entrar');
    expect(find.text('El correo o la contraseña no son correctos.'), findsOne);
    await t.escribir('Contraseña', 'Tareas2025');
    await t.tocar('Entrar');
    expect(find.text('Mis tareas'), findsOne);
  });

  testWidgets('sin conexión se avisa y el cambio vuelve atrás', (t) async {
    final s = await _cuentas();
    await s.empezar('Ana');
    await s.guardar(tarea('a', titulo: 'De hoy'));
    s.caido = true;
    await t.abrir(s);
    expect(find.textContaining('Son las tareas de la última vez'), findsOne);
    await t.tocar(_casilla('De hoy'));
    expect(find.textContaining('No hay conexión'), findsOne);
    expect(t.widget<Checkbox>(_casilla('De hoy')).value, isFalse);
  });

  test('los textos se leen sobre su fondo', () {
    double razon(Color a, Color b) {
      final l = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (l[1] + .05) / (l[0] + .05);
    }

    for (final (texto, fondo) in [
      (Colors.white, cabecera),
      (Colors.white, lavandaOscura),
      (Colors.white, verde),
      (Colors.white, rojo),
      (tinta, panel),
      (tinta, papel),
      (suave, papel),
      (rojo, Colors.white),
      (verde, papel),
    ]) {
      expect(razon(texto, fondo), greaterThan(4.5), reason: '$texto sobre $fondo');
    }
    for (final c in Categoria.values) {
      expect(razon(c.color, Colors.white), greaterThan(3), reason: c.nombre);
    }
  });

  for (final (ancho, letra) in [(320.0, 1.5), (360.0, 1.0), (1200.0, 1.0)]) {
    testWidgets('nada se corta a $ancho con la letra a $letra', (t) async {
      final manejo = t.ensureSemantics();
      final s = await telefono();
      await t.abrir(s, ancho: ancho, letra: letra);
      Future<void> revisar({bool volver = true}) async {
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        for (final l in find.byType(Scrollable).evaluate().toList()) {
          if (l.mounted && (l.widget as Scrollable).axis == Axis.vertical) {
            final caja = l.renderObject! as RenderBox, centro = caja.localToGlobal(caja.size.center(Offset.zero));
            for (final y in [-3000.0, if (volver) 3000.0]) {
              await t.dragFrom(centro, Offset(0, y));
              await t.pumpAndSettle();
            }
          }
        }
      }

      await revisar();
      await t.tocar('Probar con tareas de ejemplo');
      await revisar();
      await t.tocar(find.byTooltip('Agregar una tarea'));
      await revisar();
      await t.tocar(find.byType(BackButton));
      await t.tocar(find.byType(Renglon));
      // Hacia abajo, la hoja se cierra.
      await revisar(volver: false);
      await t.tocar('Editar');
      await t.tocar(find.byType(BackButton));
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      await t.tocar(find.byTooltip('Buscar tareas'));
      await revisar();
      await t.tocar(find.byType(BackButton));
      await t.tocar('Perfil');
      await revisar();
      await t.tocar('Editar perfil');
      await revisar();
      manejo.dispose();
    });
  }
}
