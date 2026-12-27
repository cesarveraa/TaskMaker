import 'package:flutter/material.dart';

typedef Json = Map<String, dynamic>;

enum Categoria {
  estudio('Estudio', Icons.school, Color(0xFF546E7A)),
  salud('Salud', Icons.favorite, Color(0xFFD9690A)),
  casa('Casa', Icons.home, Color(0xFF2E8B3D)),
  personal('Personal', Icons.person, Color(0xFF0B83B8)),
  compras('Compras', Icons.shopping_bag, Color(0xFFD23F1C)),
  social('Social', Icons.people, Color(0xFF795548)),
  viajes('Viajes', Icons.flight, Color(0xFFD02468)),
  trabajo('Trabajo', Icons.work, Color(0xFF9A6B00)),
  otras('Otras', Icons.calendar_month_rounded, Color(0xFF8E24AA));

  const Categoria(this.nombre, this.icono, this.color);

  final String nombre;
  final IconData icono;
  final Color color;
}

enum Situacion {
  pendiente('Pendiente', 'Pendientes', Color(0xFF7082B5)),
  progreso('En progreso', 'En progreso', Color(0xFFE09A1A)),
  completada('Completada', 'Completadas', Color(0xFF0A7536));

  const Situacion(this.nombre, this.titulo, this.color);

  final String nombre;
  final String titulo;
  final Color color;
}

@immutable
class Tarea {
  const Tarea({required this.id, required this.titulo, required this.inicio, required this.fin, this.nota = '', this.categoria = Categoria.estudio, this.situacion = Situacion.pendiente});

  factory Tarea.deJson(Json j) => Tarea(
    id: j['id'] as String,
    titulo: j['titulo'] as String,
    nota: j['nota'] as String,
    categoria: Categoria.values.asNameMap()[j['categoria']] ?? Categoria.otras,
    situacion: Situacion.values.asNameMap()[j['estado']] ?? Situacion.pendiente,
    inicio: DateTime.parse(j['inicio'] as String),
    fin: DateTime.parse(j['fin'] as String),
  );

  final String id;
  final String titulo;
  final String nota;
  final Categoria categoria;
  final Situacion situacion;
  final DateTime inicio;
  final DateTime fin;

  bool get hecha => situacion == Situacion.completada;

  Json aJson() => {'id': id, 'titulo': titulo, 'nota': nota, 'categoria': categoria.name, 'estado': situacion.name, 'inicio': inicio.toIso8601String(), 'fin': fin.toIso8601String()};

  Tarea en(Situacion s) => Tarea(id: id, titulo: titulo, nota: nota, categoria: categoria, situacion: s, inicio: inicio, fin: fin);

  bool vencida(DateTime ahora) => !hecha && fin.isBefore(ahora);

  /// Si la tarea pasa por ese día, aunque empiece antes o termine después.
  bool toca(DateTime dia) => !soloDia(inicio).isAfter(dia) && !soloDia(fin).isBefore(dia);
}

DateTime soloDia(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime sumarDias(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute);
DateTime lunesDe(DateTime d) => DateTime(d.year, d.month, d.day - d.weekday + 1);
int diasEntre(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

const dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];

String mayuscula(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
String diaLargo(DateTime d) => '${dias[d.weekday - 1]} ${d.day} de ${meses[d.month - 1]}';
String hora(DateTime d) => '${d.hour}:${'${d.minute}'.padLeft(2, '0')}';

/// «hoy», «mañana», «ayer» o la fecha corta; con el año solo si no es el actual.
String diaCorto(DateTime d, DateTime hoy) => switch (diasEntre(hoy, d)) {
  0 => 'hoy',
  1 => 'mañana',
  -1 => 'ayer',
  _ => '${dias[d.weekday - 1].substring(0, 3)} ${d.day} ${meses[d.month - 1].substring(0, 3)}${d.year == hoy.year ? '' : ' ${d.year}'}',
};

String cuando(Tarea t, DateTime hoy) => mayuscula(
  diasEntre(t.inicio, t.fin) == 0 ? '${diaCorto(t.inicio, hoy)}, ${hora(t.inicio)} a ${hora(t.fin)}' : '${diaCorto(t.inicio, hoy)}, ${hora(t.inicio)}, hasta ${diaCorto(t.fin, hoy)}, ${hora(t.fin)}',
);

String duracion(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  if (h >= 48) return '${h ~/ 24} días${h % 24 == 0 ? '' : ' ${h % 24} h'}';
  return h == 0
      ? '$m min'
      : m == 0
      ? '$h h'
      : '$h h $m min';
}

String _plano(String t) {
  const con = 'áéíóúüñ', sin = 'aeiouun';
  return t.toLowerCase().split('').map((c) => con.contains(c) ? sin[con.indexOf(c)] : c).join();
}

/// Busca en el nombre, la nota y la categoría, sin fijarse en acentos.
List<Tarea> buscar(List<Tarea> tareas, String texto, [Situacion? s]) {
  final partes = _plano(texto).split(' ').where((p) => p.isNotEmpty);
  return [
    for (final t in tareas)
      if (s == null || t.situacion == s)
        if (_plano('${t.titulo} ${t.nota} ${t.categoria.nombre}') case final todo when partes.every(todo.contains)) t,
  ];
}

/// Lo que se ve en el perfil.
class Resumen {
  Resumen(List<Tarea> tareas, DateTime hoy)
    : porCategoria = {
        for (final c in Categoria.values)
          if (tareas.where((t) => t.categoria == c).length case final n when n > 0) c: n,
      },
      porSituacion = {for (final s in Situacion.values) s: tareas.where((t) => t.situacion == s).length},
      media = tareas.isEmpty ? null : Duration(minutes: (tareas.fold(0, (s, t) => s + t.fin.difference(t.inicio).inMinutes) / tareas.length).round()),
      porDia = [
        for (var i = -6; i <= 7; i++)
          if (sumarDias(soloDia(hoy), i) case final d) (d, tareas.where((t) => soloDia(t.inicio) == d).length),
      ];

  final Map<Categoria, int> porCategoria;
  final Map<Situacion, int> porSituacion;

  /// Cuánto tiempo se les reservó, en promedio.
  final Duration? media;

  /// Tareas que empiezan cada día, desde hace seis hasta dentro de siete.
  final List<(DateTime, int)> porDia;

  int get total => porSituacion.values.fold(0, (a, b) => a + b);
}
