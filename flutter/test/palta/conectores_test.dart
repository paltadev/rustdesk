// Las dos ventanas principales y la ventana chica, unidas a un programa simulado.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bot_toast/bot_toast.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/widgets/tabbar_widget.dart';
import 'package:flutter_hbb/generated_bridge.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/palta/inicio_cliente.dart';
import 'package:flutter_hbb/palta/inicio_tecnico.dart';
import 'package:flutter_hbb/palta/tarjeta_conexion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

class _Programa extends Fake implements RustdeskImpl {
  bool cliente = true;
  int estado = 1;
  int conectados = 0;
  final opciones = <String, String>{};
  final locales = <String, String>{kOptionEnableFlutterHttpOnRust: 'Y'};
  final ordenes = <String>[];
  final consultados = <List<String>>[];
  final conContrasena = <String>{};
  String claveFija = '';

  /// Las PC guardadas, por ID, y cuáles son favoritas.
  final guardadas = <String, Map<String, String>>{};
  List<String> favoritos = [];
  String _lista(Iterable<String> ids) {
    // Como el programa de verdad: las que no tienen sistema se borran.
    guardadas.removeWhere((_, pc) => (pc['platform'] ?? '').isEmpty);
    return jsonEncode([
      for (final id in ids)
        if (guardadas[id] != null) {'id': id, ...guardadas[id]!}
    ]);
  }

  @override
  bool isIncomingOnly({dynamic hint}) => cliente;
  @override
  bool isCustomClient({dynamic hint}) => true;
  @override
  bool isOutgoingOnly({dynamic hint}) => false;
  @override
  bool isDisableAb({dynamic hint}) => false;
  @override
  bool isDisableAccount({dynamic hint}) => false;
  @override
  bool isDisableGroupPanel({dynamic hint}) => true;
  @override
  bool isDisableInstallation({dynamic hint}) => false;
  @override
  bool mainIsInstalled({dynamic hint}) => true;
  @override
  String translate(
          {required String name, required String locale, dynamic hint}) =>
      name;
  @override
  String mainGetBuildinOption({required String key, dynamic hint}) => '';
  @override
  String mainGetLocalOption({required String key, dynamic hint}) =>
      locales[key] ?? '';
  @override
  Future<void> mainSetLocalOption(
          {required String key, required String value, dynamic hint}) async =>
      locales[key] = value;
  @override
  String getLocalFlutterOption({required String k, dynamic hint}) => '';
  @override
  Future<void> setLocalFlutterOption(
      {required String k, required String v, dynamic hint}) async {}
  @override
  String mainGetOptionSync({required String key, dynamic hint}) =>
      opciones[key] ?? '';
  @override
  Future<void> mainSetOption(
          {required String key, required String value, dynamic hint}) async =>
      opciones[key] = value;
  @override
  Future<String> mainGetConnectStatus({dynamic hint}) async =>
      jsonEncode({'status_num': estado, 'video_conn_count': conectados});
  @override
  String mainGetCommonSync({required String key, dynamic hint}) =>
      key == 'palta-version' ? '1.5.52' : '';
  @override
  Future<String> mainGetCommon({required String key, dynamic hint}) async =>
      key == 'permanent-password-set' ? '${claveFija.isNotEmpty}' : '';
  @override
  Future<void> mainSetCommon(
      {required String key, required String value, dynamic hint}) async {
    ordenes.add(key);
    if (key == 'palta-agregar') {
      (guardadas[value] ??= {}).putIfAbsent('platform', () => 'Windows');
    }
  }

  @override
  Future<bool> mainSetPermanentPasswordWithResult(
      {required String password, dynamic hint}) async {
    claveFija = password;
    return true;
  }

  @override
  Future<void> mainUpdateTemporaryPassword({dynamic hint}) async =>
      ordenes.add('renovar');
  @override
  Future<void> mainLoadRecentPeers({dynamic hint}) => platformFFI.tryHandle(
      {'name': 'load_recent_peers', 'peers': _lista(guardadas.keys)});
  @override
  Future<void> mainLoadFavPeers({dynamic hint}) => platformFFI
      .tryHandle({'name': 'load_fav_peers', 'peers': _lista(favoritos)});
  @override
  Future<List<String>> mainGetFav({dynamic hint}) async => favoritos;
  @override
  Future<void> mainStoreFav({required List<String> favs, dynamic hint}) async =>
      favoritos = favs;
  @override
  Future<void> mainSetPeerAlias(
          {required String id, required String alias, dynamic hint}) async =>
      (guardadas[id] ??= {})['alias'] = alias;
  @override
  Future<bool> mainPeerHasPassword({required String id, dynamic hint}) async =>
      conContrasena.contains(id);
  @override
  Future<void> queryOnlines({required List<String> ids, dynamic hint}) async =>
      consultados.add(ids);
  @override
  Future<String> mainHandleRelayId({required String id, dynamic hint}) {
    ordenes.add('conectar $id');
    // Hasta acá llega la prueba: después se abre una ventana de verdad.
    return Completer<String>().future;
  }

  // Cuando la ventana chica pregunta por un clic, responde que fue de esta PC.
  @override
  Future<void> cmCheckClickTime({required int connId, dynamic hint}) async {}
  @override
  Future<double> cmGetClickTime({dynamic hint}) async => 0;
  @override
  bool cmCanElevate({dynamic hint}) => false;
  @override
  Future<void> cmCloseConnection({required int connId, dynamic hint}) async =>
      ordenes.add('cerrar $connId');
  @override
  Future<void> cmSwitchPermission(
          {required int connId,
          required String name,
          required bool enabled,
          dynamic hint}) async =>
      ordenes.add('$name $enabled');
}

/// La ventana para elegir el archivo: siempre responde [ruta].
class _Selector extends FilePicker {
  final String? ruta;
  _Selector(this.ruta);

  @override
  Future<String?> saveFile(
          {String? dialogTitle,
          String? fileName,
          String? initialDirectory,
          FileType type = FileType.any,
          List<String>? allowedExtensions,
          bool lockParentWindow = false}) async =>
      ruta;

  @override
  Future<FilePickerResult?> pickFiles(
          {String? dialogTitle,
          String? initialDirectory,
          FileType type = FileType.any,
          List<String>? allowedExtensions,
          Function(FilePickerStatus)? onFileLoading,
          bool allowCompression = true,
          bool allowMultiple = false,
          bool withData = false,
          bool withReadStream = false,
          bool lockParentWindow = false}) async =>
      ruta == null
          ? null
          : FilePickerResult(
              [PlatformFile(path: ruta, name: 'favoritos', size: 1)]);
}

void main() {
  late _Programa programa;
  final copiado = <String>[];

  setUpAll(() async {
    isTest = true;
    platformFFI.setBindingForTesting(_Programa());
    await initGlobalFFI();
    final letra = FontLoader('Lexend');
    for (final peso in ['Regular', 'Medium', 'SemiBold']) {
      letra.addFont(rootBundle.load('assets/lexend/Lexend-$peso.ttf'));
    }
    await letra.load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  setUp(() {
    programa = _Programa();
    platformFFI.setBindingForTesting(programa);
    gFFI.serverModel.serverId.text = '375 400';
    gFFI.serverModel.serverPasswd.text = '482915';
    copiado.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('window_manager'), (_) async => false);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (llamada) async {
      if (llamada.method == 'Clipboard.setData') {
        copiado.add((llamada.arguments as Map)['text']);
      }
      return null;
    });
  });

  Future<void> abrir(WidgetTester t, Widget w, Size medida) async {
    t.view.physicalSize = medida;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        navigatorKey: globalKey,
        theme: MyTheme.lightTheme,
        builder: BotToastInit(),
        home: Scaffold(body: w)));
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 50));
  }

  Future<void> esperar(WidgetTester t, [int segundos = 1]) async {
    for (var i = 0; i < segundos; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    await t.pump(const Duration(milliseconds: 300));
  }

  /// Desmonta y deja terminar los avisos que se cierran solos.
  Future<void> cerrar(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  }

  group('cliente', () {
    testWidgets('muestra los datos y los copia', (t) async {
      await abrir(
          t, const InicioCliente(errorDelSistema: ''), const Size(480, 560));
      expect(find.text('375 400'), findsOneWidget);
      expect(find.text('482 915'), findsOneWidget);
      expect(find.text('Conectarme a otra PC'), findsNothing);
      await t.tap(find.text('Copiar los datos'));
      expect(copiado, ['ID: 375 400\nContraseña: 482 915']);
      await t.tap(find.byTooltip('Cambiar la contraseña'));
      expect(programa.ordenes, ['renovar']);
      await cerrar(t);
    });

    testWidgets('sin contraseña de un solo uso muestra solo el ID', (t) async {
      gFFI.serverModel.serverPasswd.text = '-';
      await abrir(
          t, const InicioCliente(errorDelSistema: ''), const Size(480, 560));
      expect(find.text('Contraseña de un solo uso'), findsNothing);
      await t.tap(find.text('Copiar el ID'));
      expect(copiado, ['ID: 375 400']);
      await cerrar(t);
    });

    testWidgets('prepara, se conecta y corta', (t) async {
      programa.estado = 0;
      await abrir(
          t, const InicioCliente(errorDelSistema: ''), const Size(480, 560));
      expect(find.text('Preparando la conexión'), findsOneWidget);
      programa.estado = 1;
      await esperar(t);
      expect(find.text('Listo para conectarse'), findsOneWidget);
      programa.conectados = 1;
      await esperar(t);
      await t.tap(find.text('Cortar la conexión'));
      expect(programa.ordenes, ['palta-cortar']);
      programa.conectados = 0;
      await esperar(t);
      expect(find.text('Listo para conectarse'), findsOneWidget);
      await cerrar(t);
    });

    testWidgets('con el acceso apagado ofrece prenderlo', (t) async {
      programa.opciones[kOptionStopService] = 'Y';
      programa.estado = -1;
      await abrir(
          t, const InicioCliente(errorDelSistema: ''), const Size(480, 560));
      await t.tap(find.text('Prender'));
      await t.pump();
      expect(programa.opciones[kOptionStopService], isNot('Y'));
      await cerrar(t);
    });

    testWidgets('guarda y saca la contraseña fija', (t) async {
      programa.opciones[kOptionVerificationMethod] = kUseTemporaryPassword;
      await abrir(
          t, const InicioCliente(errorDelSistema: ''), const Size(480, 560));
      await t.tap(find.text('Ajustes'));
      await esperar(t);
      expect(find.text('Sin configurar'), findsOneWidget);
      expect(find.textContaining('Versión 1.5.52'), findsOneWidget);
      // En Linux no hay inicio con Windows.
      expect(find.text('Iniciar Palta PC Remoto con Windows'), findsNothing);
      await t.tap(find.text('Contraseña fija'));
      await esperar(t);
      await t.enterText(find.byType(TextField).first, 'palta2026');
      await t.enterText(find.byType(TextField).last, 'palta2026');
      await t.tap(find.text('Guardar'));
      await esperar(t);
      expect(programa.claveFija, 'palta2026');
      expect(find.text('Configurada'), findsOneWidget);
      await t.tap(find.text('Contraseña fija'));
      await esperar(t);
      await t.tap(find.text('Sacar la contraseña'));
      await esperar(t);
      expect(programa.claveFija, '');
      await cerrar(t);
    });
  });

  group('técnico', () {
    setUp(() async {
      programa.cliente = false;
      programa.guardadas['101200311'] = {
        'hostname': 'DESKTOP-EJEMPLO1',
        'platform': 'Windows'
      };
    });

    testWidgets('favoritos: agrega, consulta, cambia el nombre y saca',
        (t) async {
      await abrir(
          t, const InicioTecnico(errorDelSistema: ''), const Size(800, 560));
      // Sin favoritos, empieza en las recientes; con el primero no se cambia sola.
      await t.tap(find.byTooltip('Agregar a favoritos'));
      await esperar(t);
      expect(programa.favoritos, ['101200311']);
      expect(find.byTooltip('Sacar de favoritos'), findsOneWidget);

      await t.tap(find.text('Favoritos'));
      await esperar(t, 2);
      expect(programa.consultados.last, ['101200311']);
      await platformFFI.tryHandle({
        'name': 'callback_query_onlines',
        'onlines': '101200311',
        'offlines': ''
      });
      await esperar(t);
      expect(find.text('En línea'), findsOneWidget);

      await t.tap(find.text('DESKTOP-EJEMPLO1'), buttons: 2);
      await esperar(t);
      await t.tap(find.text('Cambiar nombre'));
      await esperar(t);
      await t.enterText(find.byType(TextField).at(1), 'PC de Ana');
      await t.tap(find.text('Guardar'));
      await esperar(t);
      expect(programa.guardadas['101200311']!['alias'], 'PC de Ana');
      expect(find.text('PC de Ana'), findsOneWidget);

      // A mano, una PC a la que nunca se conectó; dos veces no.
      for (final esperado in [findsNothing, findsOneWidget]) {
        await t.tap(find.text('Agregar PC'));
        await esperar(t);
        await t.enterText(find.byType(TextField).at(1), 'Mostrador');
        await t.enterText(find.byType(TextField).last, '101 200 312');
        await t.tap(find.text('Guardar'));
        await esperar(t);
        expect(find.text('Esa PC ya está en favoritos.'), esperado);
      }
      await t.tap(find.text('Cancelar'));
      await esperar(t);
      expect(programa.favoritos, ['101200311', '101200312']);
      expect(find.text('Mostrador'), findsOneWidget);

      await t.tap(find.text('PC de Ana'), buttons: 2);
      await esperar(t);
      await t.tap(find.text('Sacar de favoritos'));
      await esperar(t);
      expect(programa.favoritos, ['101200312']);
      // Sigue guardada, con su nombre.
      await t.tap(find.text('Recientes'));
      await esperar(t);
      expect(find.text('PC de Ana'), findsOneWidget);
      await cerrar(t);
    });

    testWidgets('recientes: muestra cuál está en línea', (t) async {
      programa.guardadas['101200312'] = {'platform': 'Windows'};
      await abrir(
          t, const InicioTecnico(errorDelSistema: ''), const Size(800, 560));
      await esperar(t);
      expect(programa.consultados.last.toSet(), {'101200311', '101200312'});
      expect(find.text('En línea'), findsNothing);
      await platformFFI.tryHandle({
        'name': 'callback_query_onlines',
        'onlines': '101200311',
        'offlines': '101200312'
      });
      await esperar(t);
      expect(find.text('En línea'), findsOneWidget);
      expect(find.text('Apagada'), findsOneWidget);
      await cerrar(t);
    });

    testWidgets('exporta los favoritos y los importa en otro equipo',
        (t) async {
      final carpeta = Directory.systemTemp.createTempSync('palta');
      addTearDown(() => carpeta.deleteSync(recursive: true));
      FilePicker.platform = _Selector('${carpeta.path}/favoritos.json');
      Future<void> tocar(String texto) async {
        await t.runAsync(() async {
          await t.tap(find.text(texto));
          await Future.delayed(const Duration(milliseconds: 200));
        });
        await esperar(t);
      }

      programa.guardadas['101200311']!['alias'] = 'PC de Ana';
      programa.favoritos = ['101200311'];
      await abrir(
          t, const InicioTecnico(errorDelSistema: ''), const Size(800, 560));
      await tocar('Ajustes');
      await tocar('Exportar');
      expect(find.textContaining('Exportados: 1.'), findsOneWidget);

      // El otro equipo, vacío.
      programa.guardadas.clear();
      programa.favoritos = [];
      await tocar('Importar');
      expect(find.text('Agregados: 1.'), findsOneWidget);
      expect(programa.favoritos, ['101200311']);
      expect(programa.guardadas['101200311']!['alias'], 'PC de Ana');
      // Otra vez: no repite ni cambia nada.
      await tocar('Importar');
      expect(find.text('Agregados: 0. Ya estaban: 1.'), findsOneWidget);
      expect(programa.favoritos, ['101200311']);
      await cerrar(t);
    });

    testWidgets('pide la contraseña solo si no está guardada', (t) async {
      programa.conContrasena.add('101200311');
      await abrir(
          t, const InicioTecnico(errorDelSistema: ''), const Size(800, 560));
      await t.tap(find.text('DESKTOP-EJEMPLO1'));
      await esperar(t);
      expect(programa.ordenes, ['conectar 101200311']);
      // Si se cancela, no se conecta.
      await t.enterText(find.byType(TextField).first, '101 200 399');
      await t.tap(find.text('Conectar'));
      await esperar(t);
      expect(find.text('Conectar con 101 200 399'), findsOneWidget);
      await t.tap(find.text('Cancelar'));
      await esperar(t);
      expect(programa.ordenes.length, 1);
      await cerrar(t);
    });

    testWidgets('cambia el nombre que ve el cliente', (t) async {
      programa.locales['palta-nombre'] = 'Pedro - Palta PC';
      await abrir(
          t, const InicioTecnico(errorDelSistema: ''), const Size(800, 560));
      await t.tap(find.text('Ajustes'));
      await esperar(t);
      await t.enterText(find.byType(TextField), 'Soporte - Palta PC');
      await t.tap(find.text('Guardar'));
      await esperar(t);
      expect(find.text('Guardado'), findsOneWidget);
      expect(programa.locales['palta-nombre'], 'Soporte - Palta PC');
      await cerrar(t);
    });
  });

  for (final cliente in [true, false]) {
    testWidgets('barra de la ventana, cliente: $cliente', (t) async {
      programa.cliente = cliente;
      final pestanas =
          Get.put(DesktopTabController(tabType: DesktopTabType.main));
      addTearDown(Get.delete<DesktopTabController>);
      TabInfo pestana(String nombre, Widget pagina) => TabInfo(
          key: nombre,
          label: nombre,
          selectedIcon: Icons.home_sharp,
          unselectedIcon: Icons.home_outlined,
          closable: nombre != kTabLabelHomePage,
          page: pagina);
      pestanas.add(pestana(
          kTabLabelHomePage,
          cliente
              ? const InicioCliente(errorDelSistema: '')
              : const InicioTecnico(errorDelSistema: '')));
      await abrir(t, DesktopTab(controller: pestanas, showTitle: true),
          cliente ? const Size(480, 600) : const Size(800, 600));
      expect(find.text(cliente ? 'Palta PC Remoto' : 'Palta PC Remoto Técnico'),
          findsOneWidget);
      await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
              'dibujos/barra_${cliente ? 'cliente' : 'tecnico'}.png'));
      pestanas.add(pestana(kTabLabelSettingPage, const SizedBox()));
      await esperar(t);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('dibujos/barra_avanzadas_$cliente.png'));
      await cerrar(t);
    });
  }

  testWidgets('ventana chica: permisos y cortar', (t) async {
    final conectado = Client(7, true, false, false, 'Pedro - Palta PC',
        '101200300', true, true, false);
    await abrir(t, TarjetaConexion(client: conectado), const Size(300, 462));
    await t.runAsync(() async {
      await t.tap(find.text('Mouse y teclado'));
      await Future.delayed(const Duration(milliseconds: 200));
    });
    await esperar(t, 3);
    expect(programa.ordenes, ['keyboard false']);
    expect(conectado.keyboard, false);
    expect(find.text('00:03'), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.text('Cortar'));
      await Future.delayed(const Duration(milliseconds: 200));
    });
    await esperar(t);
    expect(programa.ordenes.last, 'cerrar 7');
    await cerrar(t);
  });
}
