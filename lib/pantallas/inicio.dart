import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../estilo.dart';
import '../piezas.dart';
import '../tarea.dart';
import 'buscador.dart';
import 'formulario.dart';
import 'renglon.dart';

class Inicio extends ConsumerStatefulWidget {
  const Inicio({super.key});

  @override
  ConsumerState<Inicio> createState() => _InicioState();
}

class _InicioState extends ConsumerState<Inicio> with AutomaticKeepAliveClientMixin {
  /// El día que se está mirando, o ninguno para ver todas.
  DateTime? _dia;
  late DateTime _lunes = lunesDe(ref.read(relojProvider)());

  @override
  bool get wantKeepAlive => true;

  void _elegir(DateTime? d) => setState(() {
    _dia = d;
    if (d != null) _lunes = lunesDe(d);
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tareas = ref.watch(tareasProvider), ahora = ref.watch(relojProvider)(), lista = tareas.value, dia = _dia;
    return Scaffold(
      backgroundColor: papel,
      floatingActionButton: lista == null
          ? null
          : FloatingActionButton(
              tooltip: 'Agregar una tarea',
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Formulario(dia: dia))),
              child: const Icon(Icons.add, size: 30),
            ),
      body: Column(
        children: [
          _Cabecera(lunes: _lunes, dia: dia, hoy: soloDia(ahora), tareas: lista ?? const [], elegir: _elegir, mover: (n) => setState(() => _lunes = sumarDias(_lunes, 7 * n))),
          Expanded(
            child: lista == null
                ? tareas.hasError
                      ? NoSePudo(tareas.error!, () => ref.invalidate(tareasProvider))
                      : const Cargando()
                : RefreshIndicator(
                    onRefresh: () async {
                      try {
                        await ref.read(tareasProvider.notifier).otraVez();
                      } catch (e) {
                        if (context.mounted) context.avisar(textoDe(e));
                      }
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                      children: [
                        if (ref.read(servicioProvider).atrasado) const Columna(child: _Atrasado()),
                        if (dia != null)
                          Columna(
                            child: Row(
                              children: [
                                Expanded(child: Text(mayuscula(diaLargo(dia)), style: context.letra.titleMedium)),
                                TextButton(onPressed: () => _elegir(null), child: const Text('Ver todas')),
                              ],
                            ),
                          ),
                        for (final s in Situacion.values)
                          Columna(
                            child: _Seccion(s, [
                              for (final t in s == Situacion.completada ? lista.reversed : lista)
                                if (t.situacion == s && (dia == null || t.toca(dia))) t,
                            ], ahora),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Atrasado extends StatelessWidget {
  const _Atrasado();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFFFF0CF), borderRadius: BorderRadius.circular(12)),
    child: const Text('Sin conexión. Son las tareas de la última vez; los cambios no se pueden guardar.'),
  );
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.lunes, required this.dia, required this.hoy, required this.tareas, required this.elegir, required this.mover});

  final DateTime lunes;
  final DateTime? dia;
  final DateTime hoy;
  final List<Tarea> tareas;
  final ValueChanged<DateTime?> elegir;
  final ValueChanged<int> mover;

  @override
  Widget build(BuildContext context) {
    final fin = sumarDias(lunes, 6), blanco = context.letra.titleSmall!.copyWith(color: Colors.white);
    return Material(
      color: cabecera,
      child: SafeArea(
        bottom: false,
        child: IconTheme(
          data: const IconThemeData(color: Colors.white, size: 27),
          child: Columna(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(tooltip: 'Menú', onPressed: () => context.findRootAncestorStateOfType<ScaffoldState>()!.openDrawer(), icon: const Icon(Icons.menu)),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Mis tareas',
                            textAlign: TextAlign.center,
                            style: context.letra.displaySmall!.copyWith(color: Colors.white),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Buscar tareas',
                        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const Buscador())),
                        icon: const Icon(Icons.search),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton(tooltip: 'Semana anterior', onPressed: () => mover(-1), icon: const Icon(Icons.chevron_left)),
                      Expanded(
                        child: Center(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(foregroundColor: Colors.white),
                            onPressed: () async {
                              final d = await showDatePicker(context: context, initialDate: dia ?? hoy, firstDate: DateTime(2023), lastDate: DateTime(2060));
                              if (d != null) elegir(d);
                            },
                            icon: const Icon(Icons.calendar_month, size: 21),
                            label: Text(
                              lunes.month == fin.month ? '${mayuscula(meses[lunes.month - 1])} ${lunes.year}' : '${mayuscula(meses[lunes.month - 1])} y ${meses[fin.month - 1]}',
                              style: blanco,
                            ),
                          ),
                        ),
                      ),
                      IconButton(tooltip: 'Semana siguiente', onPressed: () => mover(1), icon: const Icon(Icons.chevron_right)),
                    ],
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < 7; i++)
                        if (sumarDias(lunes, i) case final d)
                          Expanded(
                            child: _Dia(d, elegido: d == dia, hoy: d == hoy, cuantas: tareas.where((t) => !t.hecha && t.toca(d)).length, tocar: () => elegir(d == dia ? null : d)),
                          ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dia extends StatelessWidget {
  const _Dia(this.dia, {required this.elegido, required this.hoy, required this.cuantas, required this.tocar});

  final DateTime dia;
  final bool elegido;
  final bool hoy;
  final int cuantas;
  final VoidCallback tocar;

  @override
  Widget build(BuildContext context) {
    final color = elegido ? lavandaOscura : Colors.white;
    return Semantics(
      button: true,
      selected: elegido,
      label:
          '${diaLargo(dia)}${hoy ? ', hoy' : ''}, ${switch (cuantas) {
            0 => 'sin tareas por hacer',
            1 => 'una tarea por hacer',
            _ => '$cuantas tareas por hacer',
          }}',
      excludeSemantics: true,
      onTap: tocar,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: tocar,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: elegido ? Colors.white : null,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: hoy ? Colors.white : Colors.transparent, width: 2),
          ),
          child: Column(
            children: [
              Text(
                dias[dia.weekday - 1][0].toUpperCase(),
                style: context.letra.labelSmall!.copyWith(color: color),
                textScaler: TextScaler.noScaling,
              ),
              Text(
                '${dia.day}',
                style: context.letra.titleMedium!.copyWith(color: color),
                textScaler: TextScaler.noScaling,
              ),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(shape: BoxShape.circle, color: cuantas == 0 ? Colors.transparent : color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// El panel azul de cada situación, como en la primera versión.
class _Seccion extends StatefulWidget {
  const _Seccion(this.situacion, this.tareas, this.ahora);

  final Situacion situacion;
  final List<Tarea> tareas;
  final DateTime ahora;

  @override
  State<_Seccion> createState() => _SeccionState();
}

class _SeccionState extends State<_Seccion> {
  static const _pocas = 4;
  bool _todas = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tareas, corta = widget.situacion == Situacion.completada && !_todas && t.length > _pocas, vistas = corta ? t.take(_pocas).toList() : t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
          child: Semantics(header: true, child: Text('${widget.situacion.titulo}${t.isEmpty ? '' : ' (${t.length})'}', style: context.letra.titleLarge)),
        ),
        Material(
          color: panel,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (t.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(switch (widget.situacion) {
                    Situacion.pendiente => 'No hay tareas para hacer.',
                    Situacion.progreso => 'No hay ninguna empezada.',
                    Situacion.completada => 'Todavía no hay tareas completadas.',
                  }, style: context.letra.bodyLarge),
                ),
              for (final (i, x) in vistas.indexed) ...[if (i > 0) const Divider(height: 1.5, thickness: 1.5, color: Color(0x55FFFFFF)), Renglon(x, widget.ahora, key: ValueKey(x.id))],
              if (corta)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: tinta, minimumSize: const Size.fromHeight(50)),
                  onPressed: () => setState(() => _todas = true),
                  child: Text('Ver las ${t.length}'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
