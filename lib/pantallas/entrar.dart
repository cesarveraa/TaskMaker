import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../estilo.dart';
import '../piezas.dart';
import '../reloj.dart';
import '../servicio.dart';

class Entrar extends ConsumerStatefulWidget {
  const Entrar({super.key});

  @override
  ConsumerState<Entrar> createState() => _EntrarState();
}

class _EntrarState extends ConsumerState<Entrar> {
  final _forma = GlobalKey<FormState>(), _correo = TextEditingController(), _clave = TextEditingController();
  bool _ver = false, _ocupado = false;

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_ocupado || !_forma.currentState!.validate()) return;
    setState(() => _ocupado = true);
    try {
      await ref.read(sesionProvider.notifier).entrar(_correo.text.trim(), _clave.text);
    } on Falla catch (e) {
      if (!mounted) return;
      setState(() => _ocupado = false);
      context.avisar(e.texto);
    }
  }

  @override
  Widget build(BuildContext context) => HojaDeEntrada(
    forma: _forma,
    titulo: 'Inicia sesión en tu cuenta',
    campos: [
      CampoCorreo(_correo),
      CampoClave(_clave, ver: _ver, cambiar: () => setState(() => _ver = !_ver), validar: (v) => v!.isEmpty ? 'Escribe tu contraseña.' : null, alTerminar: _entrar),
    ],
    boton: 'Entrar',
    ocupado: _ocupado,
    enviar: _entrar,
  );
}

/// Lo que comparten entrar y registrarse: el reloj arriba, los campos y el botón verde.
class HojaDeEntrada extends StatelessWidget {
  const HojaDeEntrada({super.key, required this.forma, required this.titulo, required this.campos, required this.boton, required this.ocupado, required this.enviar});

  final GlobalKey<FormState> forma;
  final String titulo;
  final List<Widget> campos;
  final String boton;
  final bool ocupado;
  final VoidCallback enviar;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Reloj(42), centerTitle: true, backgroundColor: papel, foregroundColor: tinta, systemOverlayStyle: barrasClaras),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AutofillGroup(
              child: Form(
                key: forma,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 18,
                  children: [
                    Semantics(header: true, child: Text(titulo, style: context.letra.headlineMedium)),
                    ...campos,
                    const SizedBox(height: 4),
                    FilledButton(onPressed: ocupado ? null : enviar, child: Text(ocupado ? 'Un momento…' : boton)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class CampoCorreo extends StatelessWidget {
  const CampoCorreo(this.texto, {super.key});

  final TextEditingController texto;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: texto,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    autocorrect: false,
    autofillHints: const [AutofillHints.email],
    decoration: const InputDecoration(labelText: 'Correo'),
    validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim()) ? null : 'Escribe un correo, como ana@ejemplo.com.',
  );
}

class CampoClave extends StatelessWidget {
  const CampoClave(this.texto, {super.key, this.rotulo = 'Contraseña', required this.ver, this.cambiar, required this.validar, this.nueva = false, this.alTerminar});

  final TextEditingController texto;
  final String rotulo;
  final bool ver;
  final VoidCallback? cambiar;
  final FormFieldValidator<String> validar;
  final bool nueva;
  final VoidCallback? alTerminar;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: texto,
    obscureText: !ver,
    enableSuggestions: false,
    autocorrect: false,
    textInputAction: alTerminar == null ? TextInputAction.next : TextInputAction.done,
    autofillHints: [nueva ? AutofillHints.newPassword : AutofillHints.password],
    decoration: InputDecoration(
      labelText: rotulo,
      suffixIcon: cambiar == null ? null : IconButton(tooltip: ver ? 'Ocultar la contraseña' : 'Ver la contraseña', onPressed: cambiar, icon: Icon(ver ? Icons.visibility : Icons.visibility_off)),
    ),
    validator: validar,
    onFieldSubmitted: alTerminar == null ? null : (_) => alTerminar!(),
  );
}
