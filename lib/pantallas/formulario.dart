import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../estilo.dart';
import '../piezas.dart';
import '../tarea.dart';
import 'detalle.dart';

/// Agregar una tarea o cambiar una que ya está.
class Formulario extends ConsumerStatefulWidget {
  const Formulario({super.key, this.tarea, this.dia});

  final Tarea? tarea;

  /// El día que se estaba mirando.
  final DateTime? dia;

  @override
  ConsumerState<Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<Formulario> {
  final _forma = GlobalKey<FormState>();
  late final _id = widget.tarea?.id ?? nuevoId();
  late final _titulo = TextEditingController(text: widget.tarea?.titulo), _nota = TextEditingController(text: widget.tarea?.nota);
  late Categoria _categoria = widget.tarea?.categoria ?? Categoria.estudio;
  late Situacion _situacion = widget.tarea?.situacion ?? Situacion.pendiente;
  late DateTime _inicio = widget.tarea?.inicio ?? _propuesta(), _fin = widget.tarea?.fin ?? _inicio.add(const Duration(hours: 1));
  bool _ocupado = false, _cambio = false;

  /// La próxima hora en punto; en otro día, a las nueve.
  DateTime _propuesta() {
    final ahora = ref.read(relojProvider)(), dia = widget.dia;
    return dia == null || dia == soloDia(ahora) ? DateTime(ahora.year, ahora.month, ahora.day, ahora.hour + 1) : DateTime(dia.year, dia.month, dia.day, 9);
  }

  @override
  void dispose() {
    _titulo.dispose();
    _nota.dispose();
    super.dispose();
  }

  void _poner(VoidCallback f) => setState(() {
    f();
    _cambio = true;
  });

  /// Si se mueve el inicio, el fin se mueve igual y la tarea dura lo mismo.
  void _mover(bool inicio, DateTime d) => _poner(() {
    if (inicio) {
      _fin = d.add(_fin.difference(_inicio));
      _inicio = d;
    } else {
      _fin = d;
    }
  });

  Future<void> _guardar() async {
    final bien = _forma.currentState!.validate();
    if (_ocupado || !bien || _fin.isBefore(_inicio)) return;
    setState(() => _ocupado = true);
    final nav = Navigator.of(context), t = Tarea(id: _id, titulo: _titulo.text.trim(), nota: _nota.text.trim(), categoria: _categoria, situacion: _situacion, inicio: _inicio, fin: _fin);
    if (await Cambios(context, ref).guardar(t)) {
      nav.pop();
    } else if (mounted) {
      setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_cambio || _ocupado,
    onPopInvokedWithResult: (salio, _) async {
      if (salio) return;
      final nav = Navigator.of(context);
      if (await confirmar(context, '¿Salir sin guardar?', 'Se pierde lo que escribiste.', 'Salir')) nav.pop();
    },
    child: Scaffold(
      appBar: AppBar(title: Text(widget.tarea == null ? 'Añade una nueva tarea' : 'Editar la tarea')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Columna(
            child: Form(
              key: _forma,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _titulo,
                    autofocus: widget.tarea == null,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Nombre de la tarea', counterText: ''),
                    validator: (v) => v!.trim().isEmpty ? 'Escribe qué hay que hacer.' : null,
                    onChanged: (_) => _cambio ? null : _poner(() {}),
                  ),
                  const _Rotulo('Categoría'),
                  LayoutBuilder(
                    builder: (context, espacio) => Wrap(
                      runSpacing: 10,
                      children: [
                        for (final c in Categoria.values)
                          SizedBox(width: (espacio.maxWidth / (espacio.maxWidth < 560 ? 3 : 9)).floorToDouble(), child: _BotonCategoria(c, c == _categoria, () => _poner(() => _categoria = c))),
                      ],
                    ),
                  ),
                  const _Rotulo('Cómo va'),
                  ElegirSituacion(_situacion, (s) => _poner(() => _situacion = s), alineado: WrapAlignment.start),
                  const _Rotulo('Empieza'),
                  _Momento(_inicio, 'inicio', (d) => _mover(true, d)),
                  const _Rotulo('Termina'),
                  _Momento(_fin, 'fin', (d) => _mover(false, d)),
                  if (_fin.isBefore(_inicio))
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Semantics(
                        liveRegion: true,
                        child: Text('Tiene que terminar después de empezar.', style: context.letra.bodyMedium!.copyWith(color: rojo)),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('Dura ${duracion(_fin.difference(_inicio))}.', style: context.letra.bodySmall),
                    ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _nota,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Notas', alignLabelWithHint: true, counterText: ''),
                    onChanged: (_) => _cambio ? null : _poner(() {}),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(onPressed: _ocupado ? null : _guardar, child: Text(_ocupado ? 'Un momento…' : 'Guardar')),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _BotonCategoria extends StatelessWidget {
  const _BotonCategoria(this.categoria, this.elegida, this.tocar);

  final Categoria categoria;
  final bool elegida;
  final VoidCallback tocar;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: elegida,
    label: categoria.nombre,
    excludeSemantics: true,
    onTap: tocar,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: tocar,
      child: Column(
        children: [
          Circulo(categoria, lado: 48, elegido: elegida),
          Text(categoria.nombre, style: context.letra.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    ),
  );
}

class _Rotulo extends StatelessWidget {
  const _Rotulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(texto, style: context.letra.titleMedium),
  );
}

/// Un día y una hora.
class _Momento extends StatelessWidget {
  const _Momento(this.valor, this.nombre, this.cambiar);

  final DateTime valor;
  final String nombre;
  final ValueChanged<DateTime> cambiar;

  @override
  Widget build(BuildContext context) {
    final estilo = OutlinedButton.styleFrom(
      foregroundColor: tinta,
      backgroundColor: Colors.white,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.fromLTRB(14, 5, 8, 0),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    );
    return Row(
      spacing: 10,
      children: [
        Expanded(
          flex: 3,
          child: OutlinedButton.icon(
            style: estilo,
            onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: valor, firstDate: DateTime(2023), lastDate: DateTime(2060));
              if (d != null) cambiar(DateTime(d.year, d.month, d.day, valor.hour, valor.minute));
            },
            icon: const Icon(Icons.calendar_today, size: 20),
            label: Text(
              '${mayuscula(dias[valor.weekday - 1].substring(0, 3))} ${valor.day} ${meses[valor.month - 1].substring(0, 3)} ${valor.year}',
              semanticsLabel: 'Día de $nombre: ${diaLargo(valor)} de ${valor.year}',
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: OutlinedButton.icon(
            style: estilo,
            onPressed: () async {
              final h = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(valor),
                builder: (c, hijo) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: hijo!),
              );
              if (h != null) cambiar(DateTime(valor.year, valor.month, valor.day, h.hour, h.minute));
            },
            icon: const Icon(Icons.schedule, size: 21),
            label: Text(hora(valor), semanticsLabel: 'Hora de $nombre: ${hora(valor)}'),
          ),
        ),
      ],
    );
  }
}
