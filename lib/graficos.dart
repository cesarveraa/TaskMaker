import 'dart:math';

import 'package:flutter/material.dart';

import 'estilo.dart';
import 'piezas.dart';
import 'tarea.dart';

/// Una hoja blanca con título, para cada gráfico del perfil.
class Hoja extends StatelessWidget {
  const Hoja(this.titulo, this.child, {super.key});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: linea),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titulo, style: context.letra.titleLarge),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class PorCategoria extends StatelessWidget {
  const PorCategoria(this.cuentas, {super.key});

  final Map<Categoria, int> cuentas;

  @override
  Widget build(BuildContext context) {
    final orden = cuentas.entries.toList()..sort((a, b) => b.value - a.value), mayor = orden.first.value;
    return Column(
      children: [
        for (final MapEntry(:key, :value) in orden)
          Semantics(
            label: '${key.nombre}: $value',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(key.icono, size: 22, color: key.color),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(74),
                    child: Text(key.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: value / mayor,
                        child: Container(
                          height: 16,
                          decoration: BoxDecoration(
                            color: key.color,
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('$value', style: context.letra.titleSmall),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class PorSituacion extends StatelessWidget {
  const PorSituacion(this.resumen, {super.key});

  final Resumen resumen;

  @override
  Widget build(BuildContext context) {
    final hechas = resumen.porSituacion[Situacion.completada]!;
    return Wrap(
      spacing: 26,
      runSpacing: 14,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      children: [
        SizedBox.square(
          dimension: 150,
          child: CustomPaint(
            painter: _Rosca([for (final s in Situacion.values) (s.color, resumen.porSituacion[s]!)]),
            child: Center(
              child: Text.rich(
                TextSpan(
                  text: '${(hechas * 100 / resumen.total).round()} %',
                  style: context.letra.headlineMedium,
                  children: [TextSpan(text: '\nhechas', style: context.letra.bodySmall)],
                ),
                textAlign: TextAlign.center,
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final s in Situacion.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(color: s.color, borderRadius: BorderRadius.circular(4)),
                    ),
                    const SizedBox(width: 9),
                    Text('${s.titulo}: ${resumen.porSituacion[s]}'),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Rosca extends CustomPainter {
  const _Rosca(this.partes);

  final List<(Color, int)> partes;

  @override
  void paint(Canvas c, Size s) {
    final total = partes.fold(0, (a, p) => a + p.$2), solas = partes.where((p) => p.$2 > 0).length == 1;
    final corte = solas ? 0.0 : .03;
    var desde = -pi / 2;
    for (final (color, n) in partes) {
      final arco = 2 * pi * n / total;
      if (n > 0) {
        c.drawArc(
          Rect.fromCircle(center: s.center(Offset.zero), radius: s.width / 2 - 12),
          desde + corte / 2,
          max(.01, arco - corte),
          false,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 22,
        );
      }
      desde += arco;
    }
  }

  @override
  bool shouldRepaint(_Rosca v) => v.partes.toString() != partes.toString();
}

class PorDia extends StatelessWidget {
  const PorDia(this.cuentas, this.hoy, {super.key});

  final List<(DateTime, int)> cuentas;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final mayor = cuentas.fold(1, (m, d) => max(m, d.$2));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (dia, n) in cuentas)
          Expanded(
            child: Semantics(
              label: '${diaLargo(dia)}: $n',
              excludeSemantics: true,
              child: Tooltip(
                message: '${mayuscula(diaLargo(dia))}: $n',
                triggerMode: TooltipTriggerMode.tap,
                child: Column(
                  children: [
                    Text(n == 0 ? '' : '$n', style: context.letra.labelSmall, textScaler: TextScaler.noScaling),
                    Container(
                      height: n == 0 ? 2 : 96.0 * n / mayor,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: n == 0 ? linea : lavanda,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: dia == hoy ? BoxDecoration(color: lavandaOscura, borderRadius: BorderRadius.circular(5)) : null,
                      child: Text(
                        '${dia.day}',
                        style: context.letra.labelSmall!.copyWith(color: dia == hoy ? Colors.white : suave),
                        textScaler: TextScaler.noScaling,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
