import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskmaker/estado.dart';
import 'package:taskmaker/main.dart';
import 'package:taskmaker/servicio.dart';
import 'package:taskmaker/tarea.dart';
import 'package:taskmaker/telefono.dart';

/// Miércoles 14 de octubre de 2026, a las diez y veinte.
final ahora = DateTime(2026, 10, 14, 10, 20);
final ejemplos = File('datos/ejemplos.json').readAsStringSync();

Matcher falla(String texto) => throwsA(isA<Falla>().having((f) => f.texto, 'texto', contains(texto)));

Tarea tarea(String id, {String? titulo, String nota = '', DateTime? inicio, int minutos = 60, Categoria categoria = Categoria.estudio, Situacion situacion = Situacion.pendiente}) {
  final i = inicio ?? DateTime(2026, 10, 14, 15);
  return Tarea(
    id: id,
    titulo: titulo ?? 'Tarea $id',
    nota: nota,
    categoria: categoria,
    situacion: situacion,
    inicio: i,
    fin: i.add(Duration(minutes: minutos)),
  );
}

Future<Telefono> telefono([Map<String, Object> guardado = const {}]) async {
  SharedPreferences.setMockInitialValues(guardado);
  return Telefono(await SharedPreferences.getInstance(), ejemplos, () => ahora);
}

Future<void> letras() async {
  Future<ByteData> leer(String ruta) async => ByteData.sublistView(await File(ruta).readAsBytes());
  final iconos = '${File(Platform.resolvedExecutable).parent.parent.parent.path}/material_fonts/MaterialIcons-Regular.otf';
  await (FontLoader('Dekko')..addFont(leer('fuentes/Dekko-Regular.ttf'))).load();
  if (File(iconos).existsSync()) await (FontLoader('MaterialIcons')..addFont(leer(iconos))).load();
}

extension Pasos on WidgetTester {
  Future<void> abrir(Servicio servicio, {double ancho = 360, double alto = 760, double letra = 1}) async {
    view
      ..physicalSize = Size(ancho, alto)
      ..devicePixelRatio = 1;
    platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(() {
      view.reset();
      platformDispatcher.clearTextScaleFactorTestValue();
    });
    await pumpWidget(ProviderScope(key: UniqueKey(), overrides: [servicioProvider.overrideWithValue(servicio), relojProvider.overrideWithValue(() => ahora)], child: const App()));
    await pumpAndSettle();
  }

  Finder _de(Object que) => switch (que) {
    final Finder f => f,
    final IconData i => find.byIcon(i),
    _ => find.text('$que'),
  };

  Future<void> tocar(Object que) async {
    final f = _de(que);
    if (f.first.hitTestable().evaluate().isEmpty) {
      await ensureVisible(f.first);
      await pumpAndSettle();
    }
    await tap(f.first);
    await pumpAndSettle();
  }

  Future<void> escribir(String rotulo, String texto) async {
    final f = find.ancestor(of: find.text(rotulo), matching: find.byType(TextField)).first;
    await ensureVisible(f);
    await enterText(f, texto);
    await pumpAndSettle();
  }
}
