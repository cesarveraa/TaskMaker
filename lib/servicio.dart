import 'package:flutter/material.dart';

import 'tarea.dart';

/// Lo que no se pudo hacer, con un texto para mostrar.
class Falla implements Exception {
  const Falla(this.texto);

  final String texto;

  @override
  String toString() => texto;
}

class SinConexion extends Falla {
  const SinConexion() : super('No hay conexión con el servidor. Revisa tu internet y vuelve a probar.');
}

/// La sesión ya no sirve: hay que entrar otra vez.
class SinSesion extends Falla {
  const SinSesion() : super('Vuelve a iniciar sesión.');
}

enum Cual { foto, portada }

@immutable
class Persona {
  const Persona({required this.nombre, this.correo, this.bio = '', this.foto, this.portada});

  factory Persona.deJson(Json j) => Persona(nombre: j['nombre'] as String, correo: j['correo'] as String?, bio: j['bio'] as String, foto: j['foto'] as String?, portada: j['portada'] as String?);

  final String nombre;

  /// Solo con servidor.
  final String? correo;
  final String bio;
  final String? foto;
  final String? portada;

  String? imagen(Cual c) => c == Cual.foto ? foto : portada;

  Json aJson() => {'nombre': nombre, 'correo': correo, 'bio': bio, 'foto': foto, 'portada': portada};
}

/// Las mismas reglas que el servidor, en servidor/taskmaker/app.py.
String? faltaEnClave(String c) {
  if (c.length < 8) return 'La contraseña necesita al menos 8 caracteres.';
  if (c.toLowerCase() == c) return 'La contraseña necesita una letra mayúscula.';
  if (c.toUpperCase() == c) return 'La contraseña necesita una letra minúscula.';
  if (!c.contains(RegExp('[0-9]'))) return 'La contraseña necesita un número.';
  return null;
}

/// De dónde salen los datos: del servidor, o del propio teléfono.
abstract class Servicio {
  /// Con servidor hay cuentas. Sin él, una sola persona por teléfono.
  bool get conCuentas;

  /// Si lo que se muestra es lo último que se guardó, porque no hubo internet.
  bool get atrasado;

  /// Quién usó la app la última vez, si no salió.
  Future<Persona?> abrir();
  Future<Persona> registrar(String nombre, String correo, String clave);
  Future<Persona> entrar(String correo, String clave);

  /// Empieza sin cuenta. Con [ejemplos], con las tareas de muestra.
  Future<Persona> empezar(String nombre, {bool ejemplos = false});
  Future<void> salir();

  /// Borra la cuenta y todo lo suyo. Sin servidor no se pide [clave].
  Future<void> borrarTodo(String clave);

  Future<Persona> cambiar(String nombre, String bio);
  Future<Persona> ponerImagen(Cual cual, List<int>? bytes);
  ImageProvider? imagen(String? cual);

  Future<List<Tarea>> tareas();
  Future<void> guardar(Tarea t);
  Future<void> borrar(String id);
}
