@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskmaker/servicio.dart';
import 'package:taskmaker/servidor.dart';
import 'package:taskmaker/tarea.dart';

import 'comun.dart';

/// La app contra el servidor de verdad. Se corre con la variable SERVIDOR, y el servidor con EJEMPLOS=1.
void main() {
  final direccion = Platform.environment['SERVIDOR'];
  const clave = 'Tareas2025';
  final marca = DateTime.now().microsecondsSinceEpoch;
  // Un PNG de un punto.
  final foto = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

  Future<Servidor> telefonoNuevo() async {
    SharedPreferences.setMockInitialValues({});
    return Servidor(direccion!, await SharedPreferences.getInstance());
  }

  Future<List<String>> titulos(Servicio s) async => [for (final t in await s.tareas()) t.titulo];

  group('con el servidor', skip: direccion == null ? 'Falta la variable SERVIDOR' : false, () {
    test('lo que se guarda en un teléfono se ve en otro, y nadie más lo ve', () async {
      final correo = 'app$marca@example.com', uno = await telefonoNuevo();
      expect((await uno.registrar('Ana Ñ', correo, clave)).nombre, 'Ana Ñ');
      final t = tarea('a1', titulo: 'Leer', nota: 'Página 40', categoria: Categoria.viajes, situacion: Situacion.progreso);
      await uno.guardar(t);
      await uno.guardar(t);
      await uno.guardar(tarea('b2', titulo: 'Otra'));
      await uno.borrar('b2');

      final dos = await telefonoNuevo();
      await expectLater(dos.entrar(correo, 'Mala2025'), throwsA(isA<Falla>().having((f) => f is SinSesion, 'es por la sesión', isFalse)));
      await dos.entrar(correo.toUpperCase(), clave);
      expect((await dos.tareas()).single.aJson(), t.aJson());

      final otra = await telefonoNuevo();
      await otra.registrar('Bruno', 'otro$marca@example.com', clave);
      expect(await titulos(otra), isEmpty);
      await otra.guardar(tarea('a1', titulo: 'De Bruno'));
      expect(await titulos(otra), ['De Bruno']);
      expect(await titulos(dos), ['Leer']);
    });

    test('el perfil, las fotos, salir y borrar la cuenta', () async {
      final correo = 'perfil$marca@example.com', s = await telefonoNuevo();
      await s.registrar('Ana', correo, clave);
      await s.cambiar('Ana Rojas', 'Hola');
      final con = await s.ponerImagen(Cual.foto, foto);
      expect((con.nombre, con.bio, con.portada), ('Ana Rojas', 'Hola', null));
      expect(con.foto, isNotNull);
      expect((await s.abrir())!.foto, con.foto);
      expect((await s.ponerImagen(Cual.foto, null)).foto, isNull);
      await expectLater(s.ponerImagen(Cual.portada, [1, 2, 3]), falla('No se pudo leer la foto'));

      await s.salir();
      expect(await s.abrir(), isNull);
      await s.entrar(correo, clave);
      await expectLater(s.borrarTodo('Mala2025'), throwsA(isA<Falla>()));
      expect((await s.abrir())!.nombre, 'Ana Rojas');
      await s.borrarTodo(clave);
      await expectLater(s.entrar(correo, clave), throwsA(isA<Falla>()));
    });

    test('los rechazos', () async {
      final s = await telefonoNuevo();
      await expectLater(s.registrar('Ana', 'ana@example.com', clave), falla('ya tiene una cuenta'));
      for (final c in ['Corta1', 'todominuscula1', 'TODOMAYUSCULA1', 'SinNumeros']) {
        await expectLater(s.registrar('Ana', 'x$marca@example.com', c), falla(faltaEnClave(c)!));
      }
      await s.entrar('ana@example.com', clave);
      expect((await s.tareas()).length, greaterThan(5));
      await expectLater(s.guardar(tarea('al-reves', minutos: -5)), throwsA(isA<Falla>()));
    });
  });
}
