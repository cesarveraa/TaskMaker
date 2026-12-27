import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado.dart';
import '../estilo.dart';
import '../piezas.dart';
import '../reloj.dart';
import 'inicio.dart';
import 'perfil.dart';

/// Inicio y Perfil: se cambia deslizando, con la barra de abajo o desde el menú.
class Principal extends ConsumerStatefulWidget {
  const Principal({super.key});

  @override
  ConsumerState<Principal> createState() => _PrincipalState();
}

class _PrincipalState extends ConsumerState<Principal> {
  final _paginas = PageController();
  int _cual = 0;

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _ir(int n) => _paginas.animateToPage(n, duration: const Duration(milliseconds: 250), curve: Curves.ease);

  @override
  Widget build(BuildContext context) => Scaffold(
    drawer: _Menu(alPerfil: () => _ir(1)),
    body: AnnotatedRegion(
      value: barras,
      child: PageView(controller: _paginas, onPageChanged: (n) => setState(() => _cual = n), children: const [Inicio(), Perfil()]),
    ),
    bottomNavigationBar: BottomNavigationBar(
      currentIndex: _cual,
      onTap: _ir,
      backgroundColor: Colors.white,
      selectedItemColor: lavandaOscura,
      unselectedItemColor: suave,
      selectedLabelStyle: const TextStyle(fontFamily: 'Dekko', fontSize: 18),
      unselectedLabelStyle: const TextStyle(fontFamily: 'Dekko', fontSize: 17),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Inicio'),
        BottomNavigationBarItem(icon: Icon(Icons.account_circle), label: 'Perfil'),
      ],
    ),
  );
}

class _Menu extends ConsumerWidget {
  const _Menu({required this.alPerfil});

  final VoidCallback alPerfil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final persona = ref.watch(sesionProvider).value, conCuentas = ref.watch(servicioProvider).conCuentas;
    if (persona == null) return const SizedBox();
    Future<void> salir() async {
      final sesion = ref.read(sesionProvider.notifier);
      if (conCuentas || await confirmar(context, '¿Empezar de nuevo?', 'Sin una cuenta, las tareas solo están en este equipo. Se borran todas.', 'Borrar todo')) await sesion.salir();
    }

    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 20),
          children: [
            const Center(child: Reloj(84)),
            const SizedBox(height: 10),
            Text(persona.nombre, textAlign: TextAlign.center, style: context.letra.titleLarge),
            if (persona.correo case final correo?) Text(correo, textAlign: TextAlign.center, style: context.letra.bodySmall),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.person, size: 30),
              title: Text('Mi perfil', style: context.letra.titleMedium),
              onTap: () {
                Navigator.pop(context);
                alPerfil();
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, size: 30),
              title: Text(conCuentas ? 'Cerrar sesión' : 'Empezar de nuevo', style: context.letra.titleMedium),
              onTap: salir,
            ),
            ListTile(
              leading: const Icon(Icons.info_outline, size: 30),
              title: Text('Licencias', style: context.letra.titleMedium),
              onTap: () => showLicensePage(context: context, applicationName: 'TaskMaker'),
            ),
          ],
        ),
      ),
    );
  }
}
