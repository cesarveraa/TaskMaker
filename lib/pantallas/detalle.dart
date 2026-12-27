import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../estilo.dart';
import '../piezas.dart';
import '../tarea.dart';
import 'formulario.dart';

Future<void> verTarea(BuildContext context, String id) => showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _Detalle(id));

/// Devuelve si se borró.
Future<bool> borrarTarea(BuildContext context, WidgetRef ref, Tarea t) async {
  final cambios = Cambios(context, ref);
  return await confirmar(context, '¿Borrar esta tarea?', t.titulo, 'Borrar') && await cambios.borrar(t);
}

class _Detalle extends ConsumerWidget {
  const _Detalle(this.id);

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tareasProvider).value?.where((t) => t.id == id).firstOrNull;
    // Se está cerrando porque se borró.
    if (t == null) return const SizedBox(height: 120);
    final ahora = ref.watch(relojProvider)();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        children: [
          Circulo(t.categoria, lado: 64),
          const SizedBox(height: 6),
          Text(t.categoria.nombre, style: context.letra.bodySmall),
          const SizedBox(height: 8),
          Text(t.titulo, textAlign: TextAlign.center, style: context.letra.headlineSmall),
          Text(cuando(t, ahora), textAlign: TextAlign.center),
          if (t.vencida(ahora)) Text('Ya venció', style: context.letra.bodyMedium!.copyWith(color: rojo)),
          const SizedBox(height: 14),
          Divider(color: t.categoria.color, thickness: 1.5),
          const SizedBox(height: 8),
          Text(t.nota.isEmpty ? 'Sin notas.' : t.nota, textAlign: TextAlign.center, style: context.letra.bodyLarge),
          const SizedBox(height: 20),
          ElegirSituacion(t.situacion, (s) async {
            // Si no se pudo, se cierra: el aviso sale en la pantalla de atrás.
            final nav = Navigator.of(context);
            if (!await Cambios(context, ref).guardar(t.en(s)) && nav.mounted) nav.pop();
          }),
          const SizedBox(height: 16),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Formulario(tarea: t))),
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar'),
                ),
              ),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: rojo),
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    if (await borrarTarea(context, ref, t)) nav.pop();
                  },
                  icon: const Icon(Icons.delete),
                  label: const Text('Borrar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ElegirSituacion extends StatelessWidget {
  const ElegirSituacion(this.actual, this.elegir, {super.key, this.alineado = WrapAlignment.center});

  final Situacion actual;
  final ValueChanged<Situacion> elegir;
  final WrapAlignment alineado;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: alineado,
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final s in Situacion.values)
        ChoiceChip(
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
          labelPadding: const EdgeInsets.symmetric(horizontal: 3),
          label: Text(s.nombre),
          selected: s == actual,
          selectedColor: lavandaOscura,
          labelStyle: TextStyle(fontFamily: 'Dekko', fontSize: 19, color: s == actual ? Colors.white : tinta),
          onSelected: (_) => elegir(s),
        ),
    ],
  );
}
