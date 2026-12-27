import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../estilo.dart';
import '../piezas.dart';
import '../reloj.dart';
import '../servicio.dart';
import 'entrar.dart';
import 'registro.dart';

class Bienvenida extends ConsumerWidget {
  const Bienvenida({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conCuentas = ref.watch(servicioProvider).conCuentas;
    void ir(Widget pantalla) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pantalla));
    Future<void> ejemplos() async {
      try {
        await ref.read(sesionProvider.notifier).empezar('', ejemplos: true);
      } on Falla catch (e) {
        if (context.mounted) context.avisar(e.texto);
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: AnnotatedRegion(
        value: barrasClaras,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: Reloj(150)),
                    const SizedBox(height: 26),
                    Semantics(
                      header: true,
                      child: Text('Bienvenido a TaskMaker', textAlign: TextAlign.center, style: context.letra.displaySmall),
                    ),
                    const SizedBox(height: 10),
                    Text('Organízate con TaskMaker', textAlign: TextAlign.center, style: context.letra.bodyLarge),
                    const SizedBox(height: 56),
                    if (conCuentas) ...[
                      FilledButton(onPressed: () => ir(const Registro()), child: const Text('Regístrate con tu correo')),
                      const SizedBox(height: 18),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('¿Tienes una cuenta?'),
                          TextButton(onPressed: () => ir(const Entrar()), child: const Text('Iniciar sesión')),
                        ],
                      ),
                    ] else ...[
                      FilledButton(onPressed: () => ir(const Registro()), child: const Text('Empezar')),
                      const SizedBox(height: 14),
                      OutlinedButton(onPressed: ejemplos, child: const Text('Probar con tareas de ejemplo')),
                      const SizedBox(height: 18),
                      Text('No hace falta una cuenta. Las tareas se quedan en este equipo.', textAlign: TextAlign.center, style: context.letra.bodySmall),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
