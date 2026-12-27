import 'package:flutter_test/flutter_test.dart';
import 'package:taskmaker/servicio.dart';
import 'package:taskmaker/tarea.dart';

import 'comun.dart';

void main() {
  test('las fechas se dicen como se hablan', () {
    String dia(int d, [int mes = 10, int anio = 2026]) => diaCorto(DateTime(anio, mes, d, 23), ahora);
    expect([dia(13), dia(14), dia(15), dia(16), dia(12)], ['ayer', 'hoy', 'mañana', 'vie 16 oct', 'lun 12 oct']);
    expect(dia(1, 1, 2027), 'vie 1 ene 2027');
    expect(diaLargo(ahora), 'miércoles 14 de octubre');
    expect(cuando(tarea('a'), ahora), 'Hoy, 15:00 a 16:00');
    expect(cuando(tarea('a', inicio: DateTime(2026, 10, 15, 9, 5), minutos: 26 * 60), ahora), 'Mañana, 9:05, hasta vie 16 oct, 11:05');
  });

  test('las semanas empiezan en lunes y los días se cuentan por calendario', () {
    expect(lunesDe(ahora), DateTime(2026, 10, 12));
    expect(lunesDe(DateTime(2026, 10, 12, 8)), DateTime(2026, 10, 12));
    expect(lunesDe(DateTime(2026, 11, 1)), DateTime(2026, 10, 26));
    expect(sumarDias(DateTime(2026, 12, 31), 1), DateTime(2027));
    expect(diasEntre(DateTime(2026, 10, 14, 23), DateTime(2026, 10, 15, 1)), 1);
  });

  test('la duración', () {
    expect([0, 45, 60, 95, 47 * 60, 48 * 60, 75 * 60].map((m) => duracion(Duration(minutes: m))), ['0 min', '45 min', '1 h', '1 h 35 min', '47 h', '2 días', '3 días 3 h']);
  });

  test('vence cuando pasa la hora de fin, salvo que esté hecha', () {
    final t = tarea('a', inicio: DateTime(2026, 10, 14, 9, 20));
    expect(t.vencida(ahora), isFalse, reason: 'termina justo ahora');
    expect(t.vencida(ahora.add(const Duration(minutes: 1))), isTrue);
    expect(t.en(Situacion.progreso).vencida(DateTime(2027)), isTrue);
    expect(t.en(Situacion.completada).vencida(DateTime(2027)), isFalse);
  });

  test('una tarea de varios días toca todos esos días', () {
    final t = tarea('a', inicio: DateTime(2026, 10, 14, 22), minutos: 27 * 60);
    expect([for (var d = 13; d <= 17; d++) t.toca(DateTime(2026, 10, d))], [false, true, true, true, false]);
  });

  test('buscar no se fija en acentos ni mayúsculas, y mira nota y categoría', () {
    final l = [tarea('a', titulo: 'Exposición de Física'), tarea('b', nota: 'llevar pingüino'), tarea('c', categoria: Categoria.compras, situacion: Situacion.completada)];
    List<String> ids(String t, [Situacion? s]) => [for (final x in buscar(l, t, s)) x.id];
    expect(ids('FISICA exposicion'), ['a']);
    expect(ids('pinguino'), ['b']);
    expect(ids('compras'), ['c']);
    expect(ids('fisica pinguino'), isEmpty);
    expect(ids('  '), ['a', 'b', 'c']);
    expect(ids('', Situacion.completada), ['c']);
    expect(ids('fisica', Situacion.completada), isEmpty);
  });

  test('el resumen del perfil', () {
    final r = Resumen([
      tarea('a', inicio: DateTime(2026, 10, 8, 9), minutos: 30),
      tarea('b', categoria: Categoria.salud, situacion: Situacion.completada, minutos: 90),
      tarea('c', inicio: DateTime(2026, 10, 21, 9), minutos: 61),
      tarea('lejos', inicio: DateTime(2026, 10, 22, 9)),
      tarea('antes', inicio: DateTime(2026, 10, 7, 9)),
    ], ahora);
    expect(r.total, 5);
    expect(r.porCategoria, {Categoria.estudio: 4, Categoria.salud: 1});
    expect(r.porSituacion, {Situacion.pendiente: 4, Situacion.progreso: 0, Situacion.completada: 1});
    expect(r.media, const Duration(minutes: 60));
    expect(r.porDia.length, 14);
    expect((r.porDia.first, r.porDia[6], r.porDia.last), ((DateTime(2026, 10, 8), 1), (DateTime(2026, 10, 14), 1), (DateTime(2026, 10, 21), 1)));
    expect(Resumen(const [], ahora).media, isNull);
  });

  test('una tarea va y vuelve de JSON, y lo que no se conoce no la rompe', () {
    final j = tarea('a', nota: 'algo', categoria: Categoria.viajes, situacion: Situacion.progreso).aJson();
    expect(Tarea.deJson(j).aJson(), j);
    final rara = Tarea.deJson({...j, 'categoria': 'mascotas', 'estado': 'archivada'});
    expect((rara.categoria, rara.situacion), (Categoria.otras, Situacion.pendiente));
  });

  test('las reglas de la contraseña', () {
    expect(['Corta1', 'todominuscula1', 'TODOMAYUSCULA1', 'SinNumeros', 'Tareas2025'].map((c) => faltaEnClave(c)?.split(' ').skip(2).join(' ')), [
      'necesita al menos 8 caracteres.',
      'necesita una letra mayúscula.',
      'necesita una letra minúscula.',
      'necesita un número.',
      null,
    ]);
  });
}
