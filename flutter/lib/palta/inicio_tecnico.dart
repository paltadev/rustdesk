// Ventana principal de la versión para el técnico.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

import '../common.dart';
import '../common/hbbs/hbbs.dart';
import '../consts.dart';
import '../models/peer_model.dart';
import '../models/platform_model.dart';
import '../models/state_model.dart';
import '../models/user_model.dart';
import '../utils/http_service.dart' as http;
import 'estado.dart';
import 'pantallas_cliente.dart';
import 'pantallas_tecnico.dart';
import 'tema.dart';

enum _Pagina { libreta, ajustes, detalle, claveFija }

const _sinLibreta =
    'No se pudo llegar a la libreta. Fijate que WireGuard esté prendido.';

class InicioTecnico extends StatefulWidget {
  final String errorDelSistema;
  const InicioTecnico({super.key, required this.errorDelSistema});

  @override
  State<InicioTecnico> createState() => _InicioTecnicoState();
}

class _InicioTecnicoState extends State<InicioTecnico>
    with EstadoDeAcceso, WindowListener {
  static const _eventoEnLinea = 'callback_query_onlines';

  final _id = TextEditingController();
  _Pagina _pagina = _Pagina.libreta;
  _Pagina _antes = _Pagina.ajustes;

  /// Lo último que dijo el servidor de cada ID.
  final Map<String, bool> _enLinea = {};
  Set<String> _consultados = {};
  int _segundos = 0;
  bool _minimizada = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    platformFFI.registerEventHandler(_eventoEnLinea, 'palta', (evento) async {
      if (!mounted) return;
      setState(() {
        for (final (clave, valor) in [('onlines', true), ('offlines', false)]) {
          for (final id in (evento[clave] as String).split(',')) {
            if (id.isNotEmpty) _enLinea[id] = valor;
          }
        }
      });
    });
    bind.mainLoadRecentPeers();
  }

  @override
  void dispose() {
    platformFFI.unregisterEventHandler(_eventoEnLinea, 'palta');
    windowManager.removeListener(this);
    _id.dispose();
    super.dispose();
  }

  // Lo mismo que hacía la pantalla original con la ventana principal.
  @override
  void onWindowEvent(String eventName) {
    super.onWindowEvent(eventName);
    if (eventName == 'minimize') {
      _minimizada = true;
    } else if (eventName == 'maximize' || eventName == 'restore') {
      // Windows no redibuja mientras está minimizada.
      if (_minimizada && isWindows) Get.forceAppUpdate();
      _minimizada = false;
    } else if (eventName == 'focus') {
      bind.mainLoadRecentPeers();
    }
  }

  @override
  void onWindowEnterFullScreen() => stateGlobal.resizeEdgeSize.value = 0;

  @override
  void onWindowLeaveFullScreen() => stateGlobal.resizeEdgeSize.value =
      stateGlobal.isMaximized.isTrue ? kMaximizeEdgeSize : windowResizeEdgeSize;

  @override
  void onWindowClose() {
    super.onWindowClose();
    bind.mainOnMainWindowClose();
  }

  @override
  void cadaSegundo() {
    _segundos++;
    if (_pagina == _Pagina.ajustes) leerInicioConWindows();
    // Quién está en línea: enseguida si cambió la libreta, y si no cada 10 s.
    if (_pagina == _Pagina.libreta && !_minimizada) {
      final ids = gFFI.abModel.currentAbPeers.map((e) => e.id).toSet();
      if (ids.isNotEmpty &&
          (_segundos % 10 == 0 || !_consultados.containsAll(ids))) {
        _consultados = ids;
        bind.queryOnlines(ids: ids.toList());
      }
    }
    // WireGuard puede prenderse después que el programa.
    if (_segundos % 30 == 0 && _estado == EstadoLibreta.sinConexion) {
      _reintentarLibreta();
    }
  }

  void _ir(_Pagina pagina) {
    if (pagina == _Pagina.claveFija) _antes = _pagina;
    if (pagina == _Pagina.ajustes) {
      leerInicioConWindows();
      leerClaveFija();
    }
    setState(() => _pagina = pagina);
  }

  EstadoLibreta get _estado {
    final cuenta = gFFI.userModel;
    final libreta = gFFI.abModel;
    if (cuenta.userName.isEmpty) return EstadoLibreta.sinSesion;
    if (cuenta.networkError.isNotEmpty || libreta.abPullError.isNotEmpty) {
      return EstadoLibreta.sinConexion;
    }
    // `current` es una libreta vacía de relleno hasta que llega la verdadera.
    if (libreta.currentName.isEmpty || libreta.currentAbLoading.value) {
      return EstadoLibreta.cargando;
    }
    return EstadoLibreta.lista;
  }

  void _reintentarLibreta() => gFFI.userModel.refreshCurrentUser();

  String _nombre(Peer p) => p.alias.isNotEmpty ? p.alias : p.hostname;

  Peer? _enLibreta(String id) =>
      gFFI.abModel.currentAbPeers.firstWhereOrNull((e) => e.id == id);

  List<Equipo> get _libreta => gFFI.abModel.currentAbPeers
      .map((p) => Equipo(
          id: p.id,
          nombre: _nombre(p),
          etiqueta: p.tags.join(', '),
          enLinea: _enLinea[p.id],
          enLibreta: true))
      .toList();

  List<Equipo> get _recientes => gFFI.recentPeersModel.peers.map((p) {
        final guardada = _enLibreta(p.id);
        return Equipo(
            id: p.id,
            nombre: _nombre(guardada ?? p),
            etiqueta: guardada?.tags.join(', ') ?? '',
            enLibreta: guardada != null);
      }).toList();

  Future<void> _conectar(String id, {bool archivos = false}) async {
    String? clave;
    // Sin contraseña guardada (en esta PC o en la libreta), se pide antes.
    if (!await bind.mainPeerHasPassword(id: id) &&
        (_enLibreta(id)?.hash ?? '').isEmpty) {
      if (!mounted) return;
      clave = await mostrarCuadro<String>(context, (_) => CuadroClave(id));
      if (clave == null) return;
    }
    if (!mounted) return;
    connect(context, id,
        isFileTransfer: archivos,
        password: clave == null || clave.isEmpty ? null : clave);
  }

  Future<void> _entrar() =>
      mostrarCuadro(context, (_) => CuadroEntrar(alEntrar: _iniciarSesion));

  Future<String?> _iniciarSesion(String usuario, String clave) async {
    try {
      final respuesta = await gFFI.userModel.login(LoginRequest(
          username: usuario,
          password: clave,
          id: await bind.mainGetMyId(),
          uuid: await bind.mainGetUuid(),
          autoLogin: true,
          type: HttpType.kAuthReqTypeAccount));
      final pase = respuesta.access_token;
      if (respuesta.type != HttpType.kAuthResTypeToken || pase == null) {
        return 'La libreta contestó algo que el programa no entiende.';
      }
      await bind.mainSetLocalOption(key: 'access_token', value: pase);
      unawaited(UserModel.updateOtherModels());
      return null;
    } on RequestException catch (e) {
      return e.cause.isEmpty ? 'La libreta contestó con un error.' : e.cause;
    } catch (_) {
      return _sinLibreta;
    }
  }

  /// Las acciones sobre la libreta necesitan haber entrado.
  bool _conSesion() {
    if (gFFI.userModel.isLogin) return true;
    _entrar();
    return false;
  }

  Future<void> _editar([Equipo? equipo]) async {
    if (!_conSesion()) return;
    await mostrarCuadro(context,
        (_) => CuadroEquipo(equipo: equipo, alGuardar: _guardarEquipo));
  }

  Future<String?> _guardarEquipo(Equipo e) async {
    final libreta = gFFI.abModel;
    final etiquetas = e.etiqueta
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();
    if (!e.enLibreta && libreta.idContainByCurrent(e.id)) {
      return 'Esa PC ya está en la libreta.';
    }
    if (etiquetas.isNotEmpty && !await libreta.addTags([...etiquetas])) {
      return _sinLibreta;
    }
    if (e.enLibreta) {
      final listo = await libreta.changeAlias(id: e.id, alias: e.nombre) &&
          await libreta.changeTagForPeers([e.id], etiquetas);
      if (!listo) return _sinLibreta;
    } else {
      // De una reciente se guarda también la contraseña recordada y el nombre del equipo.
      final conocida = (await _recientesCompletas())[e.id];
      final error = await libreta.addPeersTo([
        {
          ...?conocida?.toCustomJson(includingHash: true),
          'id': e.id,
          'alias': e.nombre,
          'tags': etiquetas,
        }
      ], libreta.currentName.value);
      if (error != null) return _sinLibreta;
    }
    if (await bind.mainPeerExists(id: e.id)) {
      await bind.mainSetPeerAlias(id: e.id, alias: e.nombre);
      bind.mainLoadRecentPeers();
    }
    return null;
  }

  Future<Map<String, Peer>> _recientesCompletas() async {
    final texto = await bind.mainLoadRecentPeersForAb(filter: '[]');
    if (texto.isEmpty) return {};
    return {
      for (final p in jsonDecode(texto) as List)
        p['id'] as String: Peer.fromJson(p as Map<String, dynamic>)
    };
  }

  Future<void> _guardarTodas() async {
    if (!_conSesion()) return;
    final libreta = gFFI.abModel;
    final faltan = (await _recientesCompletas())
        .values
        .where((p) => !libreta.idContainByCurrent(p.id))
        .map((p) => p.toCustomJson(includingHash: true))
        .toList();
    if (faltan.isEmpty) return;
    final error = await libreta.addPeersTo(faltan, libreta.currentName.value);
    showToast(error == null
        ? 'Listo: ${faltan.length == 1 ? 'se guardó una PC' : 'se guardaron ${faltan.length} PC'} en la libreta.'
        : _sinLibreta);
  }

  Future<void> _accion(Equipo e, AccionEquipo accion) async {
    switch (accion) {
      case AccionEquipo.conectar:
        await _conectar(e.id);
      case AccionEquipo.archivos:
        await _conectar(e.id, archivos: true);
      case AccionEquipo.editar:
        await _editar(e);
      case AccionEquipo.sacar:
        if (!_conSesion()) return;
        final si = await mostrarCuadro<bool>(context, (_) => CuadroSacar(e));
        if (si == true && !await gFFI.abModel.deletePeers([e.id])) {
          showToast(_sinLibreta);
        }
    }
  }

  Future<String?> _guardarNombre(String nombre) async {
    if (!gFFI.userModel.isLogin) {
      return 'Primero entrá a tu libreta: el nombre se guarda ahí.';
    }
    try {
      final api = await bind.mainGetApiServer();
      final respuesta = await http.post(Uri.parse('$api/api/nombre'),
          headers: {...getHttpHeaders(), 'Content-Type': 'application/json'},
          body: jsonEncode({'display_name': nombre}));
      if (respuesta.statusCode != 200) {
        return 'No se pudo guardar. Usá hasta 40 letras, sin símbolos raros.';
      }
      gFFI.userModel.refreshCurrentUser();
      return null;
    } catch (_) {
      return _sinLibreta;
    }
  }

  void _verDatosDeEstaPC() => mostrarCuadro(
      context,
      (contexto) => CuadroEstaPC(datos: datosDeAcceso(alVerDetalle: () {
            Navigator.pop(contexto);
            _ir(_Pagina.detalle);
          })));

  @override
  Widget build(BuildContext context) => switch (_pagina) {
        _Pagina.libreta => AnimatedBuilder(
            animation: Listenable.merge(
                [gFFI.abModel.peersModel, gFFI.recentPeersModel]),
            builder: (_, __) => Obx(() {
                  stateGlobal.updateUrl.value;
                  return PantallaTecnico(
                      id: _id,
                      libreta: _libreta,
                      recientes: _recientes,
                      estado: _estado,
                      aviso: aviso(widget.errorDelSistema),
                      alConectar: _conectar,
                      alPasarArchivos: (id) => _conectar(id, archivos: true),
                      alGuardar: _editar,
                      alGuardarTodas: _guardarTodas,
                      alAgregar: _editar,
                      alAccion: _accion,
                      alEntrar: _entrar,
                      alReintentar: _reintentarLibreta,
                      alVerDatos: _verDatosDeEstaPC,
                      alVerAjustes: () => _ir(_Pagina.ajustes));
                })),
        _Pagina.ajustes => Obx(() {
            final cuenta = gFFI.userModel;
            return PantallaAjustesTecnico(
                // Al entrar o salir de la cuenta cambia el nombre guardado.
                key: ValueKey(cuenta.userName.value),
                nombre: cuenta.displayNameOrUserName,
                alGuardarNombre: _guardarNombre,
                cuenta: cuenta.userName.isEmpty ? null : cuenta.userName.value,
                inicioConWindows: inicioConWindows,
                claveFija: claveFija,
                version: versionPalta,
                alVolver: () => _ir(_Pagina.libreta),
                alCuenta: cuenta.userName.isEmpty
                    ? _entrar
                    : () => gFFI.userModel.logOut(),
                alCambiarInicio: cambiarInicioConWindows,
                alVerClaveFija: () => _ir(_Pagina.claveFija),
                alVerAvanzadas: verAvanzadas);
          }),
        _Pagina.detalle => PantallaDetalleClave(
            alVolver: () => _ir(_Pagina.libreta),
            alConfigurarFija: () => _ir(_Pagina.claveFija)),
        _Pagina.claveFija => PantallaClaveFija(
            configurada: claveFija,
            volverA: _antes == _Pagina.ajustes ? 'Ajustes' : 'Volver',
            alVolver: () => _ir(_antes),
            alGuardar: guardarClaveFija),
      };
}
