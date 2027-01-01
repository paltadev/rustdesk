// Ventana principal de la versión para el técnico.
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

import '../common.dart';
import '../consts.dart';
import '../models/peer_model.dart';
import '../models/platform_model.dart';
import '../models/state_model.dart';
import 'archivo_favoritos.dart';
import 'estado.dart';
import 'pantallas_cliente.dart';
import 'pantallas_tecnico.dart';
import 'tema.dart';

enum _Pagina { principal, ajustes, detalle, claveFija }

/// El nombre que ve el cliente (src/palta.rs).
const _opcionNombre = 'palta-nombre';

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
  _Pagina _pagina = _Pagina.principal;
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
    _cargar();
  }

  @override
  void dispose() {
    platformFFI.unregisterEventHandler(_eventoEnLinea, 'palta');
    windowManager.removeListener(this);
    _id.dispose();
    super.dispose();
  }

  void _cargar() {
    bind.mainLoadFavPeers();
    bind.mainLoadRecentPeers();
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
      _cargar();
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
    // Quién está en línea: enseguida si aparece una PC nueva, y si no cada 10 s.
    if (_pagina == _Pagina.principal && !_minimizada) {
      final ids = {
        for (final p in gFFI.favoritePeersModel.peers) p.id,
        for (final p in gFFI.recentPeersModel.peers) p.id,
      };
      if (ids.isNotEmpty &&
          (_segundos % 10 == 0 || !_consultados.containsAll(ids))) {
        _consultados = ids;
        bind.queryOnlines(ids: ids.toList());
      }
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

  String _nombre(Peer p) => p.alias.isNotEmpty ? p.alias : p.hostname;

  List<Equipo> get _favoritos => gFFI.favoritePeersModel.peers
      .map((p) => Equipo(
          id: p.id,
          nombre: _nombre(p),
          enLinea: _enLinea[p.id],
          favorito: true))
      .toList()
    ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));

  List<Equipo> get _recientes {
    final favoritos = gFFI.favoritePeersModel.peers.map((p) => p.id).toSet();
    return gFFI.recentPeersModel.peers
        .map((p) => Equipo(
            id: p.id,
            nombre: _nombre(p),
            enLinea: _enLinea[p.id],
            favorito: favoritos.contains(p.id)))
        .toList();
  }

  Future<void> _conectar(String id, {bool archivos = false}) async {
    String? clave;
    // Sin contraseña guardada, se pide antes.
    if (!await bind.mainPeerHasPassword(id: id)) {
      if (!mounted) return;
      final elegida =
          await mostrarCuadro<ClaveElegida>(context, (_) => CuadroClave(id));
      if (elegida == null) return;
      clave = elegida.clave;
      await bind.mainSetCommon(
          key: 'palta-recordar', value: elegida.recordar ? id : '');
    }
    if (!mounted) return;
    connect(context, id,
        isFileTransfer: archivos,
        password: clave == null || clave.isEmpty ? null : clave);
  }

  Future<String?> _agregar(Equipo e) async {
    return await _agregarVarios([e]) == 0
        ? 'Esa PC ya está en favoritos.'
        : null;
  }

  /// Devuelve cuántas agregó: las que ya eran favoritas quedan como estaban.
  Future<int> _agregarVarios(List<Equipo> equipos) async {
    final favoritos = await bind.mainGetFav();
    final nuevas = equipos.where((e) => !favoritos.contains(e.id)).toList();
    for (final e in nuevas) {
      await bind.mainSetCommon(key: 'palta-agregar', value: e.id);
      if (e.nombre.isNotEmpty) {
        await bind.mainSetPeerAlias(id: e.id, alias: e.nombre);
      }
    }
    if (nuevas.isNotEmpty) {
      await bind
          .mainStoreFav(favs: [...favoritos, for (final e in nuevas) e.id]);
      _cargar();
    }
    return nuevas.length;
  }

  Future<String?> _exportar() async {
    try {
      final favoritos = _favoritos;
      final ruta = await FilePicker.platform.saveFile(
          dialogTitle: 'Exportar los favoritos',
          fileName: nombreDelArchivo(DateTime.now()),
          initialDirectory: Platform.environment['HOME'],
          type: FileType.custom,
          allowedExtensions: ['json']);
      if (ruta == null) return null;
      await File(ruta).writeAsString(escribirFavoritos(favoritos), flush: true);
      return 'Exportados: ${favoritos.length}. Archivo: $ruta';
    } catch (e) {
      debugPrint('No se pudieron exportar los favoritos: $e');
      return 'No se pudo guardar el archivo.';
    }
  }

  Future<String?> _importar() async {
    try {
      final elegido = await FilePicker.platform.pickFiles(
          dialogTitle: 'Importar favoritos',
          initialDirectory: Platform.environment['HOME'],
          type: FileType.custom,
          allowedExtensions: ['json']);
      final ruta = elegido?.files.firstOrNull?.path;
      if (ruta == null) return null;
      final leidos = leerFavoritos(await File(ruta).readAsString());
      if (leidos == null) return 'Ese archivo no es de favoritos.';
      final agregados = await _agregarVarios(leidos);
      final repetidos = leidos.length - agregados;
      return 'Agregados: $agregados.'
          '${repetidos == 0 ? '' : ' Ya estaban: $repetidos.'}';
    } catch (e) {
      debugPrint('No se pudieron importar los favoritos: $e');
      return 'No se pudo leer el archivo.';
    }
  }

  Future<String?> _cambiarNombre(Equipo e) async {
    await bind.mainSetPeerAlias(id: e.id, alias: e.nombre);
    _cargar();
    return null;
  }

  Future<void> _cambiarFavorito(Equipo e) async {
    final favoritos = (await bind.mainGetFav()).where((id) => id != e.id);
    await bind.mainStoreFav(favs: [...favoritos, if (!e.favorito) e.id]);
    _cargar();
  }

  Future<void> _accion(Equipo e, AccionEquipo accion) async {
    switch (accion) {
      case AccionEquipo.conectar:
        await _conectar(e.id);
      case AccionEquipo.archivos:
        await _conectar(e.id, archivos: true);
      case AccionEquipo.nombre:
        await mostrarCuadro(
            context, (_) => CuadroEquipo(equipo: e, alGuardar: _cambiarNombre));
      case AccionEquipo.favorito:
        await _cambiarFavorito(e);
    }
  }

  Future<String?> _guardarNombre(String nombre) async {
    await bind.mainSetLocalOption(key: _opcionNombre, value: nombre);
    return null;
  }

  void _verDatosDeEstaPC() => mostrarCuadro(
      context,
      (contexto) => CuadroEstaPC(datos: datosDeAcceso(alVerDetalle: () {
            Navigator.pop(contexto);
            _ir(_Pagina.detalle);
          })));

  @override
  Widget build(BuildContext context) => switch (_pagina) {
        _Pagina.principal => AnimatedBuilder(
            animation: Listenable.merge(
                [gFFI.favoritePeersModel, gFFI.recentPeersModel]),
            builder: (_, __) => Obx(() {
                  stateGlobal.updateUrl.value;
                  return PantallaTecnico(
                      id: _id,
                      favoritos: _favoritos,
                      recientes: _recientes,
                      aviso: aviso(widget.errorDelSistema),
                      alConectar: _conectar,
                      alPasarArchivos: (id) => _conectar(id, archivos: true),
                      alAgregar: () => mostrarCuadro(
                          context, (_) => CuadroEquipo(alGuardar: _agregar)),
                      alAccion: _accion,
                      alVerDatos: _verDatosDeEstaPC,
                      alVerAjustes: () => _ir(_Pagina.ajustes));
                })),
        _Pagina.ajustes => AnimatedBuilder(
            animation: gFFI.favoritePeersModel,
            builder: (_, __) => PantallaAjustesTecnico(
                nombre: bind.mainGetLocalOption(key: _opcionNombre),
                alGuardarNombre: _guardarNombre,
                alExportar: _favoritos.isEmpty ? null : _exportar,
                alImportar: _importar,
                inicioConWindows: inicioConWindows,
                claveFija: claveFija,
                version: versionPalta,
                alVolver: () => _ir(_Pagina.principal),
                alCambiarInicio: cambiarInicioConWindows,
                alVerClaveFija: () => _ir(_Pagina.claveFija),
                alVerAvanzadas: verAvanzadas)),
        _Pagina.detalle => PantallaDetalleClave(
            alVolver: () => _ir(_Pagina.principal),
            alConfigurarFija: () => _ir(_Pagina.claveFija)),
        _Pagina.claveFija => PantallaClaveFija(
            configurada: claveFija,
            volverA: _antes == _Pagina.ajustes ? 'Ajustes' : 'Volver',
            alVolver: () => _ir(_antes),
            alGuardar: guardarClaveFija),
      };
}
