import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'estado.dart';
import 'estilo.dart';
import 'servicio.dart';
import 'tarea.dart';

extension Atajos on BuildContext {
  TextTheme get letra => Theme.of(this).textTheme;
  void avisar(String texto) => ScaffoldMessenger.of(this).avisar(texto);
}

extension Avisos on ScaffoldMessengerState {
  void avisar(String texto, {String? accion, VoidCallback? hacer}) {
    // Se cierra al salir de la sesión.
    if (!mounted) return;
    hideCurrentSnackBar();
    showSnackBar(
      SnackBar(
        content: Text(texto),
        persist: false,
        action: accion == null ? null : SnackBarAction(label: accion, textColor: const Color(0xFFBFE8CC), onPressed: hacer!),
      ),
    );
  }
}

String textoDe(Object e) => e is Falla ? e.texto : 'Algo no salió bien. Vuelve a probar.';

/// En pantallas anchas, el contenido no se estira.
class Columna extends StatelessWidget {
  const Columna({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: child),
  );
}

class Cargando extends StatelessWidget {
  const Cargando({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator(semanticsLabel: 'Cargando'));
}

class NoSePudo extends StatelessWidget {
  const NoSePudo(this.error, this.otraVez, {super.key});

  final Object error;
  final VoidCallback otraVez;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(textoDe(error), textAlign: TextAlign.center, style: context.letra.titleMedium),
          const SizedBox(height: 20),
          FilledButton(onPressed: otraVez, child: const Text('Probar otra vez')),
        ],
      ),
    ),
  );
}

/// El círculo blanco con el icono y el borde del color de la categoría.
class Circulo extends StatelessWidget {
  const Circulo(this.categoria, {super.key, this.lado = 46, this.elegido = false, this.apagado = false});

  final Categoria categoria;
  final double lado;
  final bool elegido;
  final bool apagado;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: apagado ? .6 : 1,
    child: Container(
      width: lado,
      height: lado,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: elegido ? categoria.color : Colors.white,
        border: Border.all(color: categoria.color, width: 2.5),
      ),
      child: Icon(categoria.icono, size: lado * .54, color: elegido ? Colors.white : categoria.color),
    ),
  );
}

/// Pregunta antes de borrar.
Future<bool> confirmar(BuildContext context, String titulo, String texto, String si) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: rojo),
            onPressed: () => Navigator.pop(c, true),
            child: Text(si),
          ),
        ],
      ),
    ) ??
    false;

/// Los cambios de las tareas, con su aviso. No depende del renglón que se tocó: al cambiar de panel, ese renglón ya no está.
class Cambios {
  Cambios(BuildContext context, WidgetRef ref) : _avisos = ScaffoldMessenger.of(context), _tareas = ref.read(tareasProvider.notifier);

  final ScaffoldMessengerState _avisos;
  final Tareas _tareas;

  Future<bool> _probar(Future<void> hecho) async {
    try {
      await hecho;
      return true;
    } on Falla catch (e) {
      _avisos.avisar(e.texto);
      return false;
    }
  }

  Future<bool> guardar(Tarea t) => _probar(_tareas.guardar(t));

  Future<void> marcar(Tarea t, bool hecha) async {
    if (await guardar(t.en(hecha ? Situacion.completada : Situacion.pendiente)) && hecha) {
      _avisos.avisar('Completada: ${t.titulo}', accion: 'Deshacer', hacer: () => guardar(t));
    }
  }

  Future<bool> borrar(Tarea t) async {
    final bien = await _probar(_tareas.borrar(t.id));
    if (bien) _avisos.avisar('Se borró: ${t.titulo}', accion: 'Deshacer', hacer: () => guardar(t));
    return bien;
  }
}

/// La foto de la persona, o la primera letra de su nombre.
class Retrato extends ConsumerWidget {
  const Retrato(this.persona, {super.key, this.radio = 45, this.imagen});

  final Persona persona;
  final double radio;

  /// Una que todavía no se guardó.
  final ImageProvider? imagen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foto = imagen ?? ref.read(servicioProvider).imagen(persona.foto);
    return CircleAvatar(
      radius: radio + 3,
      backgroundColor: Colors.white,
      child: CircleAvatar(
        radius: radio,
        backgroundColor: lavandaOscura,
        foregroundImage: foto,
        onForegroundImageError: foto == null ? null : (_, _) {},
        child: Text(
          persona.nombre.characters.first.toUpperCase(),
          style: TextStyle(fontFamily: 'Dekko', fontSize: radio, color: Colors.white),
        ),
      ),
    );
  }
}
