import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../estado.dart';
import '../estilo.dart';
import '../piezas.dart';
import '../servicio.dart';
import 'perfil.dart';

class EditarPerfil extends ConsumerStatefulWidget {
  const EditarPerfil({super.key});

  @override
  ConsumerState<EditarPerfil> createState() => _EditarPerfilState();
}

class _EditarPerfilState extends ConsumerState<EditarPerfil> {
  final _forma = GlobalKey<FormState>();
  late final Persona _persona = ref.read(sesionProvider).value!;
  late final _nombre = TextEditingController(text: _persona.nombre), _bio = TextEditingController(text: _persona.bio);
  late final bool _conCuentas = ref.read(servicioProvider).conCuentas;

  /// Lo que se cambió: una imagen nueva, o ninguna para quitar la que había.
  final Map<Cual, List<int>?> _nuevas = {};
  bool _ocupado = false;

  @override
  void dispose() {
    _nombre.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _elegir(Cual cual) async {
    try {
      // En el teléfono se guarda más chica que en el servidor, que la achica él.
      final lado = _conCuentas || cual == Cual.portada ? 1200.0 : 400.0;
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: lado, maxHeight: lado, imageQuality: 82, requestFullMetadata: false);
      final bytes = await f?.readAsBytes();
      if (bytes != null && mounted) setState(() => _nuevas[cual] = bytes);
    } on Exception {
      if (mounted) context.avisar('No se pudo abrir esa foto.');
    }
  }

  Future<void> _guardar() async {
    if (_ocupado || !_forma.currentState!.validate()) return;
    setState(() => _ocupado = true);
    final nav = Navigator.of(context);
    try {
      await ref.read(sesionProvider.notifier).cambiar(_nombre.text.trim(), _bio.text.trim(), _nuevas);
      nav.pop();
    } on Falla catch (e) {
      if (!mounted) return;
      setState(() => _ocupado = false);
      context.avisar(e.texto);
    }
  }

  Future<void> _borrarCuenta() async {
    final sesion = ref.read(sesionProvider.notifier);
    final clave = await showDialog<String>(context: context, builder: (_) => const _PedirClave());
    if (clave == null) return;
    try {
      await sesion.borrarTodo(clave);
    } on Falla catch (e) {
      if (mounted) context.avisar(e.texto);
    }
  }

  ImageProvider? _imagen(Cual c) => _nuevas.containsKey(c) ? (_nuevas[c] == null ? null : MemoryImage(Uint8List.fromList(_nuevas[c]!))) : ref.read(servicioProvider).imagen(_persona.imagen(c));

  Widget _botones(Cual c, String nombre) => Row(
    children: [
      Expanded(child: Text(nombre, style: context.letra.titleMedium)),
      TextButton(
        onPressed: () => _elegir(c),
        child: Text('Cambiar', semanticsLabel: 'Cambiar la $nombre'),
      ),
      if (_imagen(c) != null)
        TextButton(
          style: TextButton.styleFrom(foregroundColor: rojo),
          onPressed: () => setState(() => _nuevas[c] = null),
          child: Text('Quitar', semanticsLabel: 'Quitar la $nombre'),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Editar perfil')),
    body: SafeArea(
      child: SingleChildScrollView(
        child: Columna(
          child: Form(
            key: _forma,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 190,
                  child: Stack(
                    children: [
                      Positioned.fill(bottom: 45, child: Portada(_imagen(Cual.portada))),
                      Positioned(
                        left: 16,
                        bottom: 0,
                        child: Retrato(Persona(nombre: _persona.nombre), imagen: _imagen(Cual.foto)),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      _botones(Cual.foto, 'Foto'),
                      _botones(Cual.portada, 'Portada'),
                      TextFormField(
                        controller: _nombre,
                        maxLength: 80,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Nombre', counterText: ''),
                        validator: (v) => v!.trim().isEmpty ? 'Escribe tu nombre.' : null,
                      ),
                      TextFormField(
                        controller: _bio,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: 300,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(labelText: 'Sobre ti', alignLabelWithHint: true, counterText: ''),
                      ),
                      FilledButton(onPressed: _ocupado ? null : _guardar, child: Text(_ocupado ? 'Un momento…' : 'Guardar')),
                      if (_conCuentas)
                        TextButton(
                          style: TextButton.styleFrom(foregroundColor: rojo),
                          onPressed: _borrarCuenta,
                          child: const Text('Borrar mi cuenta'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PedirClave extends StatefulWidget {
  const _PedirClave();

  @override
  State<_PedirClave> createState() => _PedirClaveState();
}

class _PedirClaveState extends State<_PedirClave> {
  final _clave = TextEditingController();

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('¿Borrar tu cuenta?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        const Text('Se borran tus tareas, tus fotos y tus datos. No se puede deshacer.'),
        TextField(
          controller: _clave,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: const InputDecoration(labelText: 'Tu contraseña'),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: rojo),
        onPressed: () => Navigator.pop(context, _clave.text),
        child: const Text('Borrar'),
      ),
    ],
  );
}
