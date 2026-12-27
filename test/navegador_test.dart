@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskmaker/estado.dart';
import 'package:taskmaker/tarea.dart';
import 'package:taskmaker/telefono.dart';

/// En el navegador los números enteros son distintos: esto se prueba ahí mismo.
void main() {
  test('una tarea nueva se guarda y vuelve igual', () async {
    SharedPreferences.setMockInitialValues({});
    final guardado = await SharedPreferences.getInstance(), ahora = DateTime(2026, 10, 14, 10, 20);
    final s = Telefono(guardado, '', () => ahora);
    await s.empezar('Ana');
    final ids = {for (var i = 0; i < 50; i++) nuevoId()};
    expect(ids.length, 50);
    expect(ids.every(RegExp(r'^[0-9a-f]{32}$').hasMatch), isTrue);
    final nueva = Tarea(id: ids.first, titulo: 'Leer', inicio: ahora, fin: sumarDias(ahora, 3));
    await s.guardar(nueva);
    final vuelta = (await Telefono(guardado, '', () => ahora).tareas()).firstWhere((t) => t.id == nueva.id);
    expect(vuelta.aJson(), nueva.aJson());
  });
}
