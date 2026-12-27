import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'servicio.dart';
import 'tarea.dart';

/// Sin servidor: todo queda en el teléfono, o en el navegador.
class Telefono implements Servicio {
  Telefono(this._guardado, this._ejemplos, this._ahora) {
    try {
      if (_guardado.getString(_llave) case final t?) {
        final j = jsonDecode(t) as Json;
        _persona = Persona.deJson(j['persona'] as Json);
        _tareas = [for (final t in j['tareas'] as List) Tarea.deJson(t as Json)];
      }
    } on Object {
      // Algo se guardó mal: se empieza de nuevo.
      _persona = null;
    }
  }

  static const _llave = 'taskmaker';

  final SharedPreferences _guardado;
  final String _ejemplos;
  final DateTime Function() _ahora;
  Persona? _persona;
  List<Tarea> _tareas = [];

  /// Si no entra, queda como estaba.
  Future<void> _cambiar(Persona persona, List<Tarea> tareas) async {
    final json = jsonEncode({
      'persona': persona.aJson(),
      'tareas': [for (final t in tareas) t.aJson()],
    });
    var bien = false;
    try {
      bien = await _guardado.setString(_llave, json);
    } on Object {
      // El navegador lanza un error cuando se llena.
    }
    if (!bien) throw const Falla('No queda espacio para guardar.');
    _persona = persona;
    _tareas = tareas;
  }

  @override
  bool get conCuentas => false;
  @override
  bool get atrasado => false;

  @override
  Future<Persona?> abrir() async => _persona;

  @override
  Future<Persona> empezar(String nombre, {bool ejemplos = false}) async {
    if (!ejemplos) {
      await _cambiar(Persona(nombre: nombre), []);
      return _persona!;
    }
    final j = jsonDecode(_ejemplos) as Json, hoy = soloDia(_ahora());
    await _cambiar(Persona(nombre: (j['persona'] as Json)['nombre'] as String, bio: (j['persona'] as Json)['bio'] as String), [
      for (final (i, t) in (j['tareas'] as List).cast<Json>().indexed)
        if (DateTime(hoy.year, hoy.month, hoy.day + (t['dia'] as int), 0, t['minuto'] as int) case final inicio)
          Tarea.deJson({...t, 'id': 'ejemplo-$i', 'inicio': '$inicio', 'fin': '${inicio.add(Duration(minutes: t['dura'] as int))}'}),
    ]);
    return _persona!;
  }

  @override
  Future<Persona> registrar(String nombre, String correo, String clave) => empezar(nombre);
  @override
  Future<Persona> entrar(String correo, String clave) => throw UnsupportedError('Sin servidor no hay cuentas.');

  @override
  Future<void> salir() => borrarTodo('');

  @override
  Future<void> borrarTodo(String clave) async {
    await _guardado.remove(_llave);
    _persona = null;
    _tareas = [];
  }

  @override
  Future<Persona> cambiar(String nombre, String bio) async {
    await _cambiar(Persona(nombre: nombre, bio: bio, foto: _persona!.foto, portada: _persona!.portada), _tareas);
    return _persona!;
  }

  @override
  Future<Persona> ponerImagen(Cual cual, List<int>? bytes) async {
    final p = _persona!, nueva = bytes == null ? null : base64Encode(bytes);
    await _cambiar(Persona(nombre: p.nombre, bio: p.bio, foto: cual == Cual.foto ? nueva : p.foto, portada: cual == Cual.portada ? nueva : p.portada), _tareas);
    return _persona!;
  }

  @override
  ImageProvider? imagen(String? cual) => cual == null ? null : MemoryImage(base64Decode(cual));

  @override
  Future<List<Tarea>> tareas() async => _tareas;

  @override
  Future<void> guardar(Tarea t) => _cambiar(_persona!, [
    for (final x in _tareas)
      if (x.id != t.id) x,
    t,
  ]);

  @override
  Future<void> borrar(String id) => _cambiar(_persona!, [
    for (final x in _tareas)
      if (x.id != id) x,
  ]);
}
