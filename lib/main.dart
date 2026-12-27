import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'estado.dart';
import 'estilo.dart';
import 'pantallas/bienvenida.dart';
import 'pantallas/principal.dart';
import 'piezas.dart';
import 'servidor.dart';
import 'telefono.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Dekko'], await rootBundle.loadString('fuentes/OFL.txt'));
  });
  final guardado = await SharedPreferences.getInstance();
  final servicio = Servidor.deCompilacion.isEmpty ? Telefono(guardado, await rootBundle.loadString('datos/ejemplos.json'), DateTime.now) : Servidor(Servidor.deCompilacion, guardado);
  runApp(ProviderScope(overrides: [servicioProvider.overrideWithValue(servicio)], child: const App()));
}

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider), quien = sesion.value;
    return MaterialApp(
      // Al entrar o salir se empieza desde la primera pantalla.
      key: ValueKey(quien != null),
      title: 'TaskMaker',
      debugShowCheckedModeBanner: false,
      theme: tema(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: quien != null
          ? const Principal()
          : sesion.hasError
          ? Scaffold(body: NoSePudo(sesion.error!, () => ref.invalidate(sesionProvider)))
          : sesion.isLoading
          ? const Scaffold(body: Cargando())
          : const Bienvenida(),
    );
  }
}
