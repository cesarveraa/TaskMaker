import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'servicio.dart';
import 'tarea.dart';

/// La API de `servidor/`. Guarda lo último que recibió, para poder mirarlo sin internet.
class Servidor implements Servicio {
  Servidor(this.direccion, this._guardado, [http.Client? cliente]) : _cliente = cliente ?? http.Client();

  /// Se da al compilar: --dart-define=SERVIDOR=https://...
  static const deCompilacion = String.fromEnvironment('SERVIDOR');

  static const _sesion = 'sesion', _persona = 'persona', _tareas = 'tareas';

  final String direccion;
  final SharedPreferences _guardado;
  final http.Client _cliente;

  @override
  bool atrasado = false;

  @override
  bool get conCuentas => true;

  Future<dynamic> _pedir(String metodo, String ruta, {Object? cuerpo, List<int>? bytes}) async {
    final pedido = http.Request(metodo, Uri.parse('$direccion$ruta'));
    if (_guardado.getString(_sesion) case final s?) pedido.headers['Authorization'] = 'Bearer $s';
    if (bytes != null) {
      pedido.headers['Content-Type'] = 'image/jpeg';
      pedido.bodyBytes = bytes;
    } else if (cuerpo != null) {
      pedido.headers['Content-Type'] = 'application/json';
      pedido.body = jsonEncode(cuerpo);
    }
    final http.Response r;
    try {
      r = await _cliente.send(pedido).then(http.Response.fromStream).timeout(Duration(seconds: bytes == null ? 15 : 60));
    } on Exception {
      throw const SinConexion();
    }
    if (r.statusCode >= 500) throw const SinConexion();
    final Object? datos;
    try {
      datos = r.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      throw const SinConexion();
    }
    if (r.statusCode < 400) return datos;
    if (r.statusCode == 401) {
      await _olvidar();
      throw const SinSesion();
    }
    throw Falla(datos is Json && datos['detail'] is String ? datos['detail'] as String : 'No se pudo hacer. Vuelve a probar.');
  }

  Future<void> _olvidar() async {
    for (final l in [_sesion, _persona, _tareas]) {
      await _guardado.remove(l);
    }
  }

  Future<Persona> _recordar(dynamic j) async {
    await _guardado.setString(_persona, jsonEncode(j));
    return Persona.deJson(j as Json);
  }

  Future<Persona> _abierta(dynamic j) async {
    await _guardado.setString(_sesion, (j as Json)['sesion'] as String);
    return _recordar(j['cuenta']);
  }

  @override
  Future<Persona?> abrir() async {
    if (_guardado.getString(_sesion) == null) return null;
    try {
      return await _recordar(await _pedir('GET', '/cuenta'));
    } on SinSesion {
      return null;
    } on SinConexion {
      if (_guardado.getString(_persona) case final p?) return Persona.deJson(jsonDecode(p) as Json);
      rethrow;
    }
  }

  @override
  Future<Persona> registrar(String nombre, String correo, String clave) async => _abierta(await _pedir('POST', '/cuentas', cuerpo: {'nombre': nombre, 'correo': correo, 'clave': clave}));

  @override
  Future<Persona> entrar(String correo, String clave) async => _abierta(await _pedir('POST', '/sesiones', cuerpo: {'correo': correo, 'clave': clave}));

  @override
  Future<Persona> empezar(String nombre, {bool ejemplos = false}) => throw UnsupportedError('Con servidor hace falta una cuenta.');

  @override
  Future<void> salir() async {
    try {
      await _pedir('DELETE', '/sesiones');
    } on Falla {
      // Sin internet, la sesión queda abierta en el servidor hasta que vence.
    }
    await _olvidar();
  }

  @override
  Future<void> borrarTodo(String clave) async {
    await _pedir('POST', '/cuenta/borrar', cuerpo: {'clave': clave});
    await _olvidar();
  }

  @override
  Future<Persona> cambiar(String nombre, String bio) async => _recordar(await _pedir('PUT', '/cuenta', cuerpo: {'nombre': nombre, 'bio': bio}));

  @override
  Future<Persona> ponerImagen(Cual cual, List<int>? bytes) async => _recordar(await _pedir(bytes == null ? 'DELETE' : 'PUT', '/cuenta/${cual.name}', bytes: bytes));

  @override
  ImageProvider? imagen(String? cual) => cual == null ? null : NetworkImage('$direccion/fotos/$cual');

  List<Tarea> _leer(dynamic j) => [for (final t in j as List) Tarea.deJson(t as Json)];

  @override
  Future<List<Tarea>> tareas() async {
    try {
      final j = await _pedir('GET', '/tareas');
      atrasado = false;
      await _guardado.setString(_tareas, jsonEncode(j));
      return _leer(j);
    } on SinConexion {
      if (_guardado.getString(_tareas) case final t?) {
        atrasado = true;
        return _leer(jsonDecode(t));
      }
      rethrow;
    }
  }

  @override
  Future<void> guardar(Tarea t) => _pedir('PUT', '/tareas/${t.id}', cuerpo: t.aJson()..remove('id'));

  @override
  Future<void> borrar(String id) => _pedir('DELETE', '/tareas/$id');
}
