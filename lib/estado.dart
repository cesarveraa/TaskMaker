import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'servicio.dart';
import 'tarea.dart';

/// Se da en main.dart: el servidor o el teléfono.
final servicioProvider = Provider<Servicio>((_) => throw UnimplementedError());
final relojProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Quién está usando la app, o nadie.
final sesionProvider = AsyncNotifierProvider<Sesion, Persona?>(Sesion.new);

class Sesion extends AsyncNotifier<Persona?> {
  Servicio get _servicio => ref.read(servicioProvider);

  @override
  Future<Persona?> build() => ref.watch(servicioProvider).abrir();

  Future<void> registrar(String nombre, String correo, String clave) async => state = AsyncData(await _servicio.registrar(nombre, correo, clave));
  Future<void> entrar(String correo, String clave) async => state = AsyncData(await _servicio.entrar(correo, clave));
  Future<void> empezar(String nombre, {bool ejemplos = false}) async => state = AsyncData(await _servicio.empezar(nombre, ejemplos: ejemplos));

  Future<void> salir() async {
    await _servicio.salir();
    state = const AsyncData(null);
  }

  Future<void> borrarTodo(String clave) async {
    await _servicio.borrarTodo(clave);
    state = const AsyncData(null);
  }

  /// La sesión venció mientras se usaba.
  void vencida() => state = const AsyncData(null);

  Future<void> cambiar(String nombre, String bio, Map<Cual, List<int>?> imagenes) async {
    state = AsyncData(await _servicio.cambiar(nombre, bio));
    for (final MapEntry(:key, :value) in imagenes.entries) {
      state = AsyncData(await _servicio.ponerImagen(key, value));
    }
  }
}

final tareasProvider = AsyncNotifierProvider<Tareas, List<Tarea>>(Tareas.new);

class Tareas extends AsyncNotifier<List<Tarea>> {
  @override
  Future<List<Tarea>> build() async {
    // Otra persona, otras tareas.
    if (!ref.watch(sesionProvider.select((s) => s.value != null))) return const [];
    return _pedir(() async => _ordenar(await ref.read(servicioProvider).tareas()));
  }

  Future<T> _pedir<T>(Future<T> Function() hacer) async {
    try {
      return await hacer();
    } on SinSesion {
      ref.read(sesionProvider.notifier).vencida();
      rethrow;
    }
  }

  static List<Tarea> _ordenar(Iterable<Tarea> l) => [...l]..sort((a, b) => a.fin.compareTo(b.fin) != 0 ? a.fin.compareTo(b.fin) : a.id.compareTo(b.id));

  /// Se ve enseguida; si no se pudo guardar, vuelve atrás y avisa.
  Future<void> _cambiar(List<Tarea> Function(List<Tarea>) cambio, Future<void> Function(Servicio) hacer, String id) async {
    final antes = state.requireValue.where((t) => t.id == id).firstOrNull;
    state = AsyncData(_ordenar(cambio(state.requireValue)));
    try {
      await _pedir(() => hacer(ref.read(servicioProvider)));
    } on SinSesion {
      // Ya no son de nadie: no se vuelven a poner.
      rethrow;
    } catch (_) {
      if (state.value case final l?) state = AsyncData(_ordenar([...l.where((t) => t.id != id), ?antes]));
      rethrow;
    }
  }

  Future<void> guardar(Tarea t) => _cambiar((l) => [...l.where((x) => x.id != t.id), t], (s) => s.guardar(t), t.id);
  Future<void> borrar(String id) => _cambiar((l) => [...l.where((x) => x.id != id)], (s) => s.borrar(id), id);

  /// Vuelve a pedirlas, sin borrar las que se ven.
  Future<void> otraVez() async => state = AsyncData(await _pedir(() async => _ordenar(await ref.read(servicioProvider).tareas())));
}

String nuevoId() {
  final azar = Random.secure();
  // De a 16 bits: en el navegador, 1 << 32 da 0.
  return [for (var i = 0; i < 8; i++) azar.nextInt(1 << 16).toRadixString(16).padLeft(4, '0')].join();
}
