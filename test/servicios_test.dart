import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskmaker/estado.dart';
import 'package:taskmaker/servicio.dart';
import 'package:taskmaker/servidor.dart';
import 'package:taskmaker/tarea.dart';
import 'package:taskmaker/telefono.dart';

import 'comun.dart';

http.Response _json(Object? j, [int codigo = 200]) => http.Response.bytes(utf8.encode(jsonEncode(j)), codigo);

const _cuenta = {'nombre': 'Ana Ñ', 'correo': 'ana@example.com', 'bio': '', 'foto': 'abc', 'portada': null};

void main() {
  group('en el teléfono', () {
    test('todo sigue ahí al volver a abrir', () async {
      final t = await telefono();
      expect(await t.abrir(), isNull);
      await t.empezar('Ana');
      await t.guardar(tarea('a'));
      await t.guardar(tarea('b'));
      await t.guardar(tarea('a', titulo: 'Otra'));
      await t.borrar('b');
      await t.cambiar('Ana Rojas', 'Hola');
      await t.ponerImagen(Cual.foto, [1, 2, 3]);
      await t.ponerImagen(Cual.portada, [4]);

      final otra = Telefono(await SharedPreferences.getInstance(), ejemplos, () => ahora), p = (await otra.abrir())!;
      expect((p.nombre, p.bio), ('Ana Rojas', 'Hola'));
      expect((otra.imagen(p.foto)! as MemoryImage).bytes, [1, 2, 3]);
      expect((otra.imagen(p.portada)! as MemoryImage).bytes, [4]);
      expect([for (final t in await otra.tareas()) t.titulo], ['Otra']);
      expect((await otra.ponerImagen(Cual.foto, null)).foto, isNull);
      expect((await otra.abrir())!.portada, isNotNull);

      await otra.salir();
      final vacia = Telefono(await SharedPreferences.getInstance(), ejemplos, () => ahora);
      expect(await vacia.abrir(), isNull);
      expect(await vacia.tareas(), isEmpty);
    });

    test('los ejemplos caen alrededor de hoy', () async {
      final t = await telefono();
      await t.empezar('', ejemplos: true);
      final l = await t.tareas();
      expect(l.length, 12);
      expect({for (final x in l) x.situacion}, Situacion.values.toSet());
      expect(l.where((x) => x.toca(soloDia(ahora))), isNotEmpty);
      expect(l.every((x) => diasEntre(ahora, x.inicio).abs() < 15 && !x.fin.isBefore(x.inicio)), isTrue);
    });

    test('si lo guardado está roto, se empieza de nuevo', () async {
      expect(await (await telefono({'taskmaker': '{"persona": 3'})).abrir(), isNull);
      expect(await (await telefono({'taskmaker': '{"persona": {"nombre": "A", "bio": ""}, "tareas": [{}]}'})).abrir(), isNull);
    });
  });

  group('con el servidor', () {
    late List<http.Request> pedidos;
    late Future<http.Response> Function(http.Request) responde;
    late SharedPreferences guardado;

    Future<Servidor> servidor([Map<String, Object> antes = const {}]) async {
      SharedPreferences.setMockInitialValues(antes);
      guardado = await SharedPreferences.getInstance();
      pedidos = [];
      return Servidor(
        'http://api',
        guardado,
        MockClient((p) {
          pedidos.add(p);
          return responde(p);
        }),
      );
    }

    test('al entrar guarda la sesión y la usa', () async {
      responde = (p) async => p.url.path == '/sesiones' ? _json({'sesion': 'llave', 'cuenta': _cuenta}, 201) : _json([tarea('a').aJson()]);
      final s = await servidor();
      final p = await s.entrar('ana@example.com', 'Tareas2025');
      expect(p.nombre, 'Ana Ñ');
      expect(jsonDecode(pedidos.single.body), {'correo': 'ana@example.com', 'clave': 'Tareas2025'});
      expect(pedidos.single.headers, isNot(contains('Authorization')));
      expect((await s.tareas()).single.id, 'a');
      expect(pedidos.last.headers['Authorization'], 'Bearer llave');
      expect((s.imagen(p.foto)! as NetworkImage).url, 'http://api/fotos/abc');
      expect(s.imagen(null), isNull);
    });

    test('sin internet muestra lo último, y avisa', () async {
      responde = (p) async => p.url.path == '/cuenta' ? _json(_cuenta) : _json([tarea('a').aJson()]);
      final s = await servidor({'sesion': 'llave'});
      await s.abrir();
      await s.tareas();
      expect(s.atrasado, isFalse);
      for (final caida in <Future<http.Response> Function(http.Request)>[
        (_) async => throw http.ClientException('no'),
        (_) async => http.Response('<html>', 502),
        (_) async => http.Response('<html>', 200),
      ]) {
        responde = caida;
        expect((await s.abrir())!.nombre, 'Ana Ñ');
        expect((await s.tareas()).single.id, 'a');
        expect(s.atrasado, isTrue);
        await expectLater(s.guardar(tarea('b')), throwsA(isA<SinConexion>()));
      }
      responde = (_) async => _json(<Object>[]);
      expect(await s.tareas(), isEmpty);
      expect(s.atrasado, isFalse);
    });

    test('sin internet y sin nada guardado, lo dice', () async {
      responde = (_) async => throw http.ClientException('no');
      final s = await servidor({'sesion': 'llave'});
      await expectLater(s.abrir(), throwsA(isA<SinConexion>()));
      await expectLater(s.tareas(), throwsA(isA<SinConexion>()));
    });

    test('una sesión vencida se olvida, con todo lo guardado', () async {
      responde = (_) async => _json({'detail': 'Vuelve a iniciar sesión.'}, 401);
      final s = await servidor({'sesion': 'llave', 'persona': jsonEncode(_cuenta), 'tareas': '[]'});
      expect(await s.abrir(), isNull);
      expect(guardado.getKeys(), isEmpty);
      expect(await s.abrir(), isNull);
      expect(pedidos.length, 1, reason: 'sin sesión no hay nada que preguntar');
    });

    test('al salir se olvida aunque no haya internet', () async {
      responde = (_) async => throw http.ClientException('no');
      final s = await servidor({'sesion': 'llave', 'persona': '{}', 'tareas': '[]'});
      await s.salir();
      expect(guardado.getKeys(), isEmpty);
    });

    test('los rechazos llegan con su texto', () async {
      final s = await servidor();
      responde = (_) async => _json({'detail': 'Ese correo ya tiene una cuenta.'}, 409);
      await expectLater(s.registrar('A', 'a@b.c', 'Tareas2025'), falla('Ese correo ya tiene'));
      responde = (_) async => _json({'detail': <Object>[]}, 422);
      await expectLater(s.registrar('A', 'a@b.c', 'Tareas2025'), falla('No se pudo hacer'));
      expect(guardado.getKeys(), isEmpty);
    });
  });

  group('el estado', () {
    late http.Response respuesta;

    Future<ProviderContainer> abrir() async {
      SharedPreferences.setMockInitialValues({'sesion': 'llave'});
      final s = Servidor(
        'http://api',
        await SharedPreferences.getInstance(),
        MockClient(
          (p) async => switch ((p.method, p.url.path)) {
            ('GET', '/cuenta') => _json(_cuenta),
            ('GET', '/tareas') => _json([tarea('tarde', inicio: DateTime(2026, 10, 15)).aJson(), tarea('pronto').aJson()]),
            _ => respuesta,
          },
        ),
      );
      final c = ProviderContainer(overrides: [servicioProvider.overrideWithValue(s)]);
      addTearDown(c.dispose);
      c.listen(tareasProvider, (_, _) {});
      await c.read(sesionProvider.future);
      await c.read(tareasProvider.future);
      return c;
    }

    List<String> ids(ProviderContainer c) => [for (final t in c.read(tareasProvider).requireValue) t.id];

    test('ordena por la hora de fin y muestra el cambio enseguida', () async {
      respuesta = _json(null);
      final c = await abrir();
      expect(ids(c), ['pronto', 'tarde']);
      final guardando = c.read(tareasProvider.notifier).guardar(tarea('ya', inicio: DateTime(2026, 10, 14, 1)));
      expect(ids(c), ['ya', 'pronto', 'tarde']);
      await guardando;
      await c.read(tareasProvider.notifier).borrar('pronto');
      expect(ids(c), ['ya', 'tarde']);
    });

    test('si no se pudo guardar, vuelve a como estaba', () async {
      respuesta = _json(null, 503);
      final c = await abrir(), n = c.read(tareasProvider.notifier);
      await expectLater(n.guardar(tarea('nueva')), throwsA(isA<SinConexion>()));
      expect(ids(c), ['pronto', 'tarde']);
      await expectLater(n.guardar(tarea('pronto', titulo: 'Cambiada')), throwsA(isA<SinConexion>()));
      expect(c.read(tareasProvider).requireValue.first.titulo, 'Tarea pronto');
      await expectLater(n.borrar('tarde'), throwsA(isA<SinConexion>()));
      expect(ids(c), ['pronto', 'tarde']);
    });

    test('si la sesión venció, vuelve a pedir que entre', () async {
      respuesta = _json({'detail': 'Vuelve a iniciar sesión.'}, 401);
      final c = await abrir();
      await expectLater(c.read(tareasProvider.notifier).guardar(tarea('nueva')), throwsA(isA<SinSesion>()));
      expect(c.read(sesionProvider).value, isNull);
      expect(await c.read(tareasProvider.future), isEmpty);
    });

    test('los identificadores sirven para el servidor y no se repiten', () {
      final l = {for (var i = 0; i < 200; i++) nuevoId()};
      expect(l.length, 200);
      expect(l.every(RegExp(r'^[a-z0-9-]{1,40}$').hasMatch), isTrue);
    });
  });
}
