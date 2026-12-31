// Las dos ventanas principales y la ventana chica, unidas a un programa y una libreta simulados.
import 'dart:async';
import 'dart:convert';

import 'package:bot_toast/bot_toast.dart';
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
  bool libretaPrendida = true;
  final opciones = <String, String>{};
  final locales = <String, String>{kOptionEnableFlutterHttpOnRust: 'Y'};
  final ordenes = <String>[];
  final consultados = <List<String>>[];
  final conContrasena = <String>{};
  String claveFija = '';
  String nombre = 'Pedro - Palta PC';
  Map<String, dynamic> libreta = {'tags': [], 'peers': [], 'tag_colors': '{}'};
  String recientes = '[]';
  final _respuestas = <String, String>{};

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
      key == 'palta-version' ? '1.5.50' : '';
  @override
  Future<String> mainGetCommon({required String key, dynamic hint}) async =>
      key == 'permanent-password-set' ? '${claveFija.isNotEmpty}' : '';
  @override
  Future<void> mainSetCommon(
          {required String key, required String value, dynamic hint}) async =>
      ordenes.add(key);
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
  Future<void> mainLoadRecentPeers({dynamic hint}) async =>
      platformFFI.tryHandle({'name': 'load_recent_peers', 'peers': recientes});
  @override
  Future<String> mainLoadRecentPeersForAb(
          {required String filter, dynamic hint}) async =>
      recientes;
  @override
  Future<bool> mainPeerHasPassword({required String id, dynamic hint}) async =>
      conContrasena.contains(id);
  @override
  Future<bool> mainPeerExists({required String id, dynamic hint}) async =>
      false;
  @override
  Future<void> queryOnlines({required List<String> ids, dynamic hint}) async =>
      consultados.add(ids);
  @override
  Future<String> mainHandleRelayId({required String id, dynamic hint}) {
    ordenes.add('conectar $id');
    // Hasta acá llega la prueba: después se abre una ventana de verdad.
    return Completer<String>().future;
  }

  @override
  Future<String> mainGetMyId({dynamic hint}) async => '375400';
  @override
  Future<String> mainGetUuid({dynamic hint}) async => 'uuid';
  @override
  String mainGetLoginDeviceInfo({dynamic hint}) => '{}';
  @override
  Future<String> mainGetApiServer({dynamic hint}) async => 'http://libreta';
  @override
  Future<void> mainClearAb({dynamic hint}) async {}
  @override
  Future<void> mainSaveAb({required String json, dynamic hint}) async {}
  @override
  Future<void> mainClearGroup({dynamic hint}) async {}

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

  @override
  Future<void> mainHttpRequest(
      {required String url,
      required String method,
      String? body,
      required String header,
      dynamic hint}) async {
    final ruta = Uri.parse(url).path;
    final pase = (jsonDecode(header) as Map)['Authorization'];
    if (!libretaPrendida) {
      _respuestas.remove(url);
      return;
    }
    var codigo = 200;
    Object? cuerpo;
    final ficha = {'name': 'pedro', 'display_name': nombre, 'status': 1};
    if (ruta == '/api/login') {
      final d = jsonDecode(body!) as Map;
      if (d['username'] == 'pedro' && d['password'] == 'correcta1') {
        cuerpo = {'type': 'access_token', 'access_token': 't', 'user': ficha};
      } else {
        codigo = 401;
        cuerpo = {'error': 'Usuario o contraseña incorrectos'};
      }
    } else if (pase != 'Bearer t') {
      codigo = 401;
      cuerpo = {'error': 'Hay que volver a entrar a la libreta'};
    } else if (ruta == '/api/currentUser') {
      cuerpo = ficha;
    } else if (ruta == '/api/nombre') {
      nombre = (jsonDecode(body!) as Map)['display_name'];
      cuerpo = ficha;
    } else if (ruta == '/api/ab' && method == 'get') {
      cuerpo = {'licensed_devices': 0, 'data': jsonEncode(libreta)};
    } else if (ruta == '/api/ab') {
      libreta = jsonDecode((jsonDecode(body!) as Map)['data']);
    } else {
      codigo = 404;
      cuerpo = {'error': 'no existe'};
    }
    _respuestas[url] = jsonEncode({
      'body': cuerpo == null ? '' : jsonEncode(cuerpo),
      'headers': {'content-type': 'application/json; charset=utf-8'},
      'status_code': codigo
    });
  }

  @override
  Future<String?> mainGetHttpStatus(
          {required String url, dynamic hint}) async =>
      _respuestas[url];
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
      expect(find.textContaining('Versión 1.5.50'), findsOneWidget);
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
      programa.recientes = jsonEncode([
        {'id': '101200311', 'hostname': 'DESKTOP-EJEMPLO1', 'hash': 'abc'},
      ]);
      await gFFI.userModel.reset(resetOther: true);
    });

    Future<void> entrar(WidgetTester t, String clave) async {
      await t.enterText(find.byType(TextField).at(1), 'pedro');
      await t.enterText(find.byType(TextField).at(2), clave);
      await t.tap(find.text('Entrar').last);
      await esperar(t);
    }

    testWidgets('entra, guarda, consulta, edita, saca y se conecta', (t) async {
      await abrir(
          t, const InicioTecnico(errorDelSistema: ''), const Size(800, 560));
      await t.tap(find.text('Entrar'));
      await esperar(t);
      await entrar(t, 'mala');
      expect(find.text('Usuario o contraseña incorrectos'), findsOneWidget);
      await entrar(t, 'correcta1');
      expect(find.text('Entrar a tu libreta'), findsNothing);
      expect(find.text('Libreta guardada en tu servidor'), findsOneWidget);

      // De recientes a la libreta, con la contraseña recordada.
      await t.tap(find.text('Recientes'));
      await esperar(t);
      await t.tap(find.text('Guardar'));
      await esperar(t);
      await t.enterText(find.byType(TextField).at(1), 'Notebook de Ana');
      await t.enterText(find.byType(TextField).last, 'Comercio, Familia');
      await t.tap(find.text('Guardar').last);
      await esperar(t);
      var guardada = (programa.libreta['peers'] as List).single;
      expect(guardada['alias'], 'Notebook de Ana');
      expect(guardada['hostname'], 'DESKTOP-EJEMPLO1');
      expect(guardada['hash'], 'abc');
      expect(guardada['tags'], ['Comercio', 'Familia']);
      expect(find.text('En la libreta'), findsOneWidget);

      await t.tap(find.text('Libreta'));
      await esperar(t, 2);
      expect(programa.consultados.last, ['101200311']);
      await platformFFI.tryHandle({
        'name': 'callback_query_onlines',
        'onlines': '101200311',
        'offlines': ''
      });
      await esperar(t);
      expect(find.text('En línea'), findsOneWidget);

      // Con la contraseña guardada en la libreta no la vuelve a pedir.
      await t.tap(find.text('Notebook de Ana'));
      await esperar(t);
      expect(programa.ordenes, ['conectar 101200311']);
      // Sin contraseña guardada, la pide; si se cancela, no se conecta.
      await t.enterText(find.byType(TextField).first, '101 200 399');
      await t.tap(find.text('Conectar'));
      await esperar(t);
      expect(find.text('Conectar con 101 200 399'), findsOneWidget);
      await t.tap(find.text('Cancelar'));
      await esperar(t);
      expect(programa.ordenes.length, 1);

      await t.tap(find.text('Notebook de Ana'), buttons: 2);
      await esperar(t);
      await t.tap(find.text('Cambiar nombre o etiqueta'));
      await esperar(t);
      await t.enterText(find.byType(TextField).at(1), 'PC de Ana');
      await t.tap(find.text('Guardar').last);
      await esperar(t);
      expect((programa.libreta['peers'] as List).single['alias'], 'PC de Ana');
      expect(find.text('PC de Ana'), findsOneWidget);

      await t.tap(find.text('PC de Ana'), buttons: 2);
      await esperar(t);
      await t.tap(find.text('Sacar de la libreta'));
      await esperar(t);
      await t.tap(find.text('Sacar'));
      await esperar(t);
      expect(programa.libreta['peers'], isEmpty);
      expect(find.text('Todavía no hay ninguna PC guardada.'), findsOneWidget);
      await cerrar(t);
    });

    testWidgets('cambia el nombre que ve el cliente', (t) async {
      await abrir(
          t, const InicioTecnico(errorDelSistema: ''), const Size(800, 560));
      await t.tap(find.text('Entrar'));
      await esperar(t);
      await entrar(t, 'correcta1');
      await t.tap(find.text('Ajustes'));
      await esperar(t);
      expect(find.text('pedro'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Soporte - Palta PC');
      await t.tap(find.text('Guardar'));
      await esperar(t);
      expect(find.text('Guardado'), findsOneWidget);
      expect(programa.nombre, 'Soporte - Palta PC');
      // Es lo que el programa le manda a la otra PC al conectarse.
      expect(jsonDecode(programa.locales['user_info']!)['display_name'],
          'Soporte - Palta PC');
      await cerrar(t);
    });

    testWidgets('sin WireGuard avisa y se recupera solo', (t) async {
      programa.locales['access_token'] = 't';
      programa.locales['user_info'] =
          jsonEncode({'name': 'pedro', 'display_name': 'Pedro - Palta PC'});
      programa.libretaPrendida = false;
      programa.libreta['peers'] = [
        {'id': '101200301', 'alias': 'PC del mostrador'}
      ];
      gFFI.userModel.refreshCurrentUser();
      await abrir(
          t, const InicioTecnico(errorDelSistema: ''), const Size(800, 560));
      await esperar(t);
      expect(find.textContaining('Fijate que WireGuard'), findsOneWidget);
      programa.libretaPrendida = true;
      await esperar(t, 32);
      expect(find.text('PC del mostrador'), findsOneWidget);
      expect(find.text('Libreta guardada en tu servidor'), findsOneWidget);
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
