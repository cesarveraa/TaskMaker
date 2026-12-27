import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../estilo.dart';
import '../graficos.dart';
import '../piezas.dart';
import '../tarea.dart';
import 'editar_perfil.dart';

class Perfil extends ConsumerWidget {
  const Perfil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final persona = ref.watch(sesionProvider).value, tareas = ref.watch(tareasProvider).value ?? const <Tarea>[], hoy = soloDia(ref.watch(relojProvider)());
    if (persona == null) return const SizedBox();
    final r = Resumen(tareas, hoy), portada = ref.read(servicioProvider).imagen(persona.portada);
    return ColoredBox(
      color: panel,
      child: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: papel,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Columna(
                child: SizedBox(
                  height: 215,
                  child: Stack(
                    children: [
                      Positioned.fill(bottom: 50, child: Portada(portada)),
                      Positioned(left: 16, bottom: 0, child: Retrato(persona)),
                      Positioned(
                        right: 12,
                        bottom: 0,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 44)),
                          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EditarPerfil())),
                          child: const Text('Editar perfil'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Columna(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(header: true, child: Text(persona.nombre, style: context.letra.headlineMedium)),
                      if (persona.correo case final c?) Text(c, style: context.letra.bodyMedium!.copyWith(color: suave)),
                      if (persona.bio.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(persona.bio)),
                      const SizedBox(height: 18),
                      if (r.total == 0)
                        Hoja('Tus gráficos', Text('Aparecen cuando agregues tu primera tarea.', style: context.letra.bodyLarge))
                      else ...[
                        Hoja('Cómo van', PorSituacion(r)),
                        Hoja('Por categoría', PorCategoria(r.porCategoria)),
                        Hoja('Por día', PorDia(r.porDia, hoy)),
                        Hoja('Duración media', Text(duracion(r.media!), style: context.letra.headlineMedium)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La imagen de arriba del perfil, o el azul de siempre.
class Portada extends StatelessWidget {
  const Portada(this.imagen, {super.key});

  final ImageProvider? imagen;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: panel,
    child: imagen == null ? null : Image(image: imagen!, fit: BoxFit.cover, excludeFromSemantics: true, errorBuilder: (_, _, _) => const SizedBox()),
  );
}
