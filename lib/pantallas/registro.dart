import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../piezas.dart';
import '../servicio.dart';
import 'entrar.dart';

/// Dos pasos: el correo con la contraseña, y después el nombre. Sin servidor, solo el nombre.
class Registro extends ConsumerStatefulWidget {
  const Registro({super.key});

  @override
  ConsumerState<Registro> createState() => _RegistroState();
}

class _RegistroState extends ConsumerState<Registro> {
  final _forma = GlobalKey<FormState>();
  final _correo = TextEditingController(), _clave = TextEditingController(), _otra = TextEditingController(), _nombre = TextEditingController(), _apellido = TextEditingController();
  late final bool _conCuentas = ref.read(servicioProvider).conCuentas;
  late int _paso = _conCuentas ? 1 : 2;
  bool _ver = false, _ocupado = false;

  @override
  void dispose() {
    for (final c in [_correo, _clave, _otra, _nombre, _apellido]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _seguir() async {
    if (_ocupado || !_forma.currentState!.validate()) return;
    if (_paso == 1) return setState(() => _paso = 2);
    setState(() => _ocupado = true);
    final nombre = '${_nombre.text.trim()} ${_apellido.text.trim()}'.trim(), sesion = ref.read(sesionProvider.notifier);
    try {
      await (_conCuentas ? sesion.registrar(nombre, _correo.text.trim(), _clave.text) : sesion.empezar(nombre));
    } on Falla catch (e) {
      if (!mounted) return;
      setState(() => _ocupado = false);
      context.avisar(e.texto);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primero = _paso == 1;
    return PopScope(
      canPop: primero || !_conCuentas,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) setState(() => _paso = 1);
      },
      child: HojaDeEntrada(
        forma: _forma,
        titulo: primero ? 'Crea una cuenta con tu correo' : '¿Cómo te llamas?',
        campos: primero
            ? [
                CampoCorreo(_correo),
                CampoClave(_clave, ver: _ver, cambiar: () => setState(() => _ver = !_ver), nueva: true, validar: (v) => faltaEnClave(v ?? '')),
                CampoClave(_otra, rotulo: 'Repite la contraseña', ver: _ver, nueva: true, validar: (v) => v == _clave.text ? null : 'Las contraseñas no son iguales.', alTerminar: _seguir),
              ]
            : [
                TextFormField(
                  key: const ValueKey('nombre'),
                  controller: _nombre,
                  autofocus: true,
                  maxLength: 39,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.givenName],
                  decoration: const InputDecoration(labelText: 'Nombre', counterText: ''),
                  validator: (v) => v!.trim().isEmpty ? 'Escribe tu nombre.' : null,
                ),
                TextFormField(
                  key: const ValueKey('apellido'),
                  controller: _apellido,
                  maxLength: 39,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.familyName],
                  decoration: const InputDecoration(labelText: 'Apellido (opcional)', counterText: ''),
                  onFieldSubmitted: (_) => _seguir(),
                ),
              ],
        boton: primero
            ? 'Siguiente'
            : _conCuentas
            ? 'Registrarme'
            : 'Empezar',
        ocupado: _ocupado,
        enviar: _seguir,
      ),
    );
  }
}
