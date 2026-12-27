import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../estilo.dart';
import '../piezas.dart';
import '../tarea.dart';
import 'renglon.dart';

class Buscador extends ConsumerStatefulWidget {
  const Buscador({super.key});

  @override
  ConsumerState<Buscador> createState() => _BuscadorState();
}

class _BuscadorState extends ConsumerState<Buscador> {
  String _texto = '';
  Situacion? _situacion;

  @override
  Widget build(BuildContext context) {
    final halladas = buscar(ref.watch(tareasProvider).value ?? const [], _texto, _situacion), ahora = ref.watch(relojProvider)();
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar tareas')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Columna(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(labelText: 'Nombre, nota o categoría', prefixIcon: Icon(Icons.search)),
                    onChanged: (t) => setState(() => _texto = t),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final s in [null, ...Situacion.values])
                        ChoiceChip(
                          label: Text(s?.titulo ?? 'Todas'),
                          selected: s == _situacion,
                          selectedColor: lavandaOscura,
                          labelStyle: TextStyle(fontFamily: 'Dekko', fontSize: 19, color: s == _situacion ? Colors.white : tinta),
                          onSelected: (_) => setState(() => _situacion = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (halladas.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('No hay tareas así.', textAlign: TextAlign.center, style: context.letra.titleMedium),
                    )
                  else
                    Material(
                      color: panel,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final (i, t) in halladas.indexed) ...[
                            if (i > 0) const Divider(height: 1.5, thickness: 1.5, color: Color(0x55FFFFFF)),
                            Renglon(t, ahora, key: ValueKey(t.id), conSituacion: true),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
