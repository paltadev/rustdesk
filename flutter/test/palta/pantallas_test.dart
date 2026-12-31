// Dibuja las pantallas propias sin el resto del programa y prueba lo que se puede tocar.
// Las imágenes de referencia se rehacen con: flutter test --update-goldens test/palta
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart' show MyTheme;
import 'package:flutter_hbb/palta/pantallas_cliente.dart';
import 'package:flutter_hbb/palta/pantallas_conexion.dart';
import 'package:flutter_hbb/palta/pantallas_tecnico.dart';
import 'package:flutter_hbb/palta/tema.dart';
import 'package:flutter_test/flutter_test.dart';

void nada() {}
Future<String?> bien(Object? _) async => null;

Widget datos({String clave = '482915', VoidCallback alCopiar = nada}) =>
    DatosDeAcceso(
        id: '375400',
        clave: clave,
        alRenovar: nada,
        alVerDetalle: nada,
        alCopiar: alCopiar);

const equipos = [
  Equipo(
      id: '101200301',
      nombre: 'Notebook mostrador',
      enLinea: true,
      enLibreta: true),
  Equipo(
      id: '101200302',
      nombre: 'PC de escritorio',
      etiqueta: 'Comercio',
      enLinea: true,
      enLibreta: true),
  Equipo(
      id: '101200303', nombre: 'Notebook HP', enLinea: false, enLibreta: true),
  Equipo(id: '101200304', enLinea: false, enLibreta: true),
];
const recientes = [
  Equipo(id: '101200301', nombre: 'Notebook mostrador', enLibreta: true),
  Equipo(id: '101200311', nombre: 'DESKTOP-EJEMPLO1'),
  Equipo(id: '101200312'),
];

Widget tecnico(
        {Lista lista = Lista.libreta,
        List<Equipo> libreta = equipos,
        EstadoLibreta estado = EstadoLibreta.lista,
        TextEditingController? id,
        void Function(String)? alConectar}) =>
    PantallaTecnico(
        id: id ?? TextEditingController(),
        libreta: libreta,
        recientes: recientes,
        estado: estado,
        listaInicial: lista,
        alConectar: alConectar ?? (_) {},
        alPasarArchivos: (_) {},
        alGuardar: (_) {},
        alGuardarTodas: nada,
        alAgregar: nada,
        alAccion: (_, __) {},
        alEntrar: nada,
        alReintentar: nada,
        alVerDatos: nada,
        alVerAjustes: nada);

const cliente = Size(480, 560);
const grande = Size(800, 560);
const chica = Size(300, 462);

Future<void> mostrar(WidgetTester t, Size medida, Widget w,
    {bool cuadro = false}) async {
  t.view.physicalSize = medida;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: MyTheme.lightTheme,
      home: Scaffold(
          backgroundColor: cuadro ? const Color(0xFF9A9F94) : Colors.white,
          body: w)));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final letra = FontLoader('Lexend');
    for (final peso in ['Regular', 'Medium', 'SemiBold']) {
      letra.addFont(rootBundle.load('assets/lexend/Lexend-$peso.ttf'));
    }
    await letra.load();
  });

  final pantallas = <String, (Size, bool, Widget)>{
    'c1_principal': (
      cliente,
      false,
      PantallaPrincipal(datos: datos(), alVerAyuda: nada, alVerAjustes: nada)
    ),
    'c1b_principal_con_aviso': (
      cliente,
      false,
      PantallaPrincipal(
          datos: datos(clave: ''),
          aviso: const Aviso('El programa no está instalado en este equipo.',
              boton: 'Instalar', alTocar: nada),
          alVerAyuda: nada,
          alVerAjustes: nada)
    ),
    'c2_detalle': (
      cliente,
      false,
      const PantallaDetalleClave(alVolver: nada, alConfigurarFija: nada)
    ),
    'c3_clave_fija': (
      cliente,
      false,
      PantallaClaveFija(
          configurada: true, alVolver: nada, alGuardar: (_) async => true)
    ),
    'c4_como_funciona': (
      cliente,
      false,
      const PantallaComoFunciona(alVolver: nada)
    ),
    'c5_ajustes': (
      cliente,
      false,
      const PantallaAjustes(
          inicioConWindows: true,
          claveFija: false,
          version: '1.5.50',
          alVolver: nada,
          alCambiarInicio: nada,
          alVerClaveFija: nada,
          alVerAvanzadas: nada)
    ),
    'c6_preparando': (
      cliente,
      false,
      const PantallaEstado.preparando(alVerAyuda: nada, alVerAjustes: nada)
    ),
    'c7_sin_internet': (
      cliente,
      false,
      PantallaEstado.sinInternet(
          alReintentar: nada, alVerAyuda: nada, alVerAjustes: nada)
    ),
    'c7b_apagado': (
      cliente,
      false,
      PantallaEstado.apagado(
          alPrender: nada, alVerAyuda: nada, alVerAjustes: nada)
    ),
    'c8_conectado': (
      cliente,
      false,
      PantallaEstado.conectado(
          alCortar: nada, alVerAyuda: nada, alVerAjustes: nada)
    ),
    'c9_pedido': (
      chica,
      false,
      const PantallaPedido(
          nombre: 'Pedro - Palta PC',
          id: '101200300',
          alAceptar: nada,
          alRechazar: nada)
    ),
    'c10_conexion': (
      chica,
      false,
      PantallaConexion(
          nombre: 'Pedro - Palta PC',
          id: '101200300',
          estado: 'Conectado',
          tiempo: const Text('03:12'),
          permisos: [
            Permiso('Mouse y teclado', true, (_) {}),
            Permiso('Copiar y pegar', true, (_) {}),
            Permiso('Sonido', false, (_) {}),
            Permiso('Archivos', true, (_) {}),
          ],
          alChat: nada,
          alCortar: nada)
    ),
    't1_entrar': (grande, true, CuadroEntrar(alEntrar: (_, __) async => null)),
    't2_libreta': (grande, false, tecnico()),
    't2b_sin_sesion': (
      grande,
      false,
      tecnico(libreta: const [], estado: EstadoLibreta.sinSesion)
    ),
    't2c_sin_conexion': (
      grande,
      false,
      tecnico(estado: EstadoLibreta.sinConexion)
    ),
    't4b_sacar': (grande, true, CuadroSacar(equipos[0])),
    't3_recientes': (grande, false, tecnico(lista: Lista.recientes)),
    't4_agregar': (grande, true, const CuadroEquipo(alGuardar: bien)),
    't5_clave': (grande, true, const CuadroClave('101200301')),
    't6_esta_pc': (grande, true, CuadroEstaPC(datos: datos())),
    't7_ajustes': (
      grande,
      false,
      const PantallaAjustesTecnico(
          nombre: 'Pedro - Palta PC',
          alGuardarNombre: bien,
          cuenta: 'pedro',
          inicioConWindows: null,
          claveFija: false,
          version: '1.5.50',
          alVolver: nada,
          alCuenta: nada,
          alCambiarInicio: nada,
          alVerClaveFija: nada,
          alVerAvanzadas: nada)
    ),
  };

  pantallas.forEach((nombre, p) => testWidgets('se dibuja $nombre', (t) async {
        await mostrar(t, p.$1, p.$3, cuadro: p.$2);
        expect(t.takeException(), isNull);
        await expectLater(
            find.byType(MaterialApp), matchesGoldenFile('dibujos/$nombre.png'));
      }));

  // Windows con el texto agrandado o la pantalla chica: se desplaza, no se corta.
  pantallas.forEach(
      (nombre, p) => testWidgets('entra con letra grande $nombre', (t) async {
            t.platformDispatcher.textScaleFactorTestValue = 1.4;
            addTearDown(t.platformDispatcher.clearAllTestValues);
            await mostrar(t, p.$1, p.$3, cuadro: p.$2);
            expect(t.takeException(), isNull);
          }));

  test('el ID se agrupa de a tres', () {
    expect(idAgrupado('375400'), '375 400');
    expect(idAgrupado('1012003001'), '1 012 003 001');
    expect(idAgrupado('101 200 300'), '101 200 300');
    expect(idAgrupado('mi-equipo'), 'mi-equipo');
    expect(idAgrupado(''), '');
  });

  test('la contraseña fija pide 8 caracteres con letras y números', () {
    expect(errorEnClaveFija('abc123'), isNotNull);
    expect(errorEnClaveFija('abcdefgh'), isNotNull);
    expect(errorEnClaveFija('12345678'), isNotNull);
    expect(errorEnClaveFija('palta2026'), isNull);
  });

  testWidgets('copiar avisa y vuelve solo', (t) async {
    var copias = 0;
    await mostrar(t, cliente, datos(alCopiar: () => copias++));
    await t.tap(find.text('Copiar los datos'));
    await t.pump();
    expect(copias, 1);
    expect(find.text('Copiados'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    expect(find.text('Copiar los datos'), findsOneWidget);
  });

  testWidgets('no guarda si las dos contraseñas no coinciden', (t) async {
    final guardadas = <String>[];
    var volvio = 0;
    await mostrar(
        t,
        cliente,
        PantallaClaveFija(
            configurada: false,
            alVolver: () => volvio++,
            alGuardar: (c) async {
              guardadas.add(c);
              return true;
            }));
    await t.enterText(find.byType(TextField).first, 'palta2026');
    await t.enterText(find.byType(TextField).last, 'palta2027');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(guardadas, isEmpty);
    expect(find.text('No es igual a la de arriba.'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'palta2026');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(guardadas, ['palta2026']);
    expect(volvio, 1);
  });

  testWidgets('la contraseña dictada con espacio se manda sin él', (t) async {
    String? clave;
    await mostrar(
        t,
        grande,
        Builder(
            builder: (context) => TextButton(
                onPressed: () async => clave = await mostrarCuadro<String>(
                    context, (_) => const CuadroClave('101200301')),
                child: const Text('abrir'))));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '482 915');
    await t.tap(find.text('Conectar'));
    await t.pumpAndSettle();
    expect(clave, '482915');
  });

  testWidgets('conecta por ID, por tarjeta y busca', (t) async {
    final conectados = <String>[];
    final id = TextEditingController(text: '101 200 399');
    await mostrar(t, grande, tecnico(id: id, alConectar: conectados.add));
    await t.tap(find.text('Conectar'));
    await t.tap(find.text('Notebook HP'));
    expect(conectados, ['101200399', '101200303']);
    await t.tap(find.byTooltip('Buscar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'comercio');
    await t.pumpAndSettle();
    expect(find.text('PC de escritorio'), findsOneWidget);
    expect(find.text('Notebook HP'), findsNothing);
    await t.enterText(find.byType(TextField).last, '101 200 303');
    await t.pumpAndSettle();
    expect(find.text('Notebook HP'), findsOneWidget);
  });
}
