import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estilo.dart';
import '../piezas.dart';
import '../tarea.dart';
import 'detalle.dart';

/// Una tarea en una lista. Se toca para verla y se mantiene apretada para borrarla.
class Renglon extends ConsumerWidget {
  const Renglon(this.tarea, this.ahora, {super.key, this.conSituacion = false});

  final Tarea tarea;
  final DateTime ahora;

  /// En la búsqueda se mezclan todas: hace falta decir cómo va cada una.
  final bool conSituacion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = tarea, vencida = t.vencida(ahora);
    return InkWell(
      onTap: () => verTarea(context, t.id),
      onLongPress: () => borrarTarea(context, ref, t),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(
          children: [
            Circulo(t.categoria, apagado: t.hecha),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.letra.titleMedium!.copyWith(height: 1.15, decoration: t.hecha ? TextDecoration.lineThrough : null),
                  ),
                  const SizedBox(height: 2),
                  if (vencida)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                      child: Text('Venció ${_el(diaCorto(t.fin, ahora))}, ${hora(t.fin)}', style: context.letra.bodySmall!.copyWith(color: rojo)),
                    )
                  else
                    Text(cuando(t, ahora), style: context.letra.bodySmall),
                  if (conSituacion) Text(t.situacion.nombre, style: context.letra.bodySmall),
                ],
              ),
            ),
            Transform.scale(
              scale: 1.25,
              child: Checkbox(
                value: t.hecha,
                semanticLabel: '${t.titulo}, completada',
                side: const BorderSide(color: tinta, width: 1.6),
                onChanged: (si) => Cambios(context, ref).marcar(t, si!),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _el(String dia) => ['hoy', 'ayer'].contains(dia) ? dia : 'el $dia';
