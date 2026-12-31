// Une la ventana chica de quien recibe la conexión con el programa.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

import '../common.dart';
import '../consts.dart';
import '../desktop/pages/server_page.dart' show checkClickTime;
import '../models/chat_model.dart';
import '../models/platform_model.dart';
import '../models/server_model.dart';
import 'pantallas_conexion.dart';
import 'tema.dart';

class TarjetaConexion extends StatefulWidget {
  final Client client;
  const TarjetaConexion({super.key, required this.client});

  @override
  State<TarjetaConexion> createState() => _TarjetaConexionState();
}

class _TarjetaConexionState extends State<TarjetaConexion>
    with AutomaticKeepAliveClientMixin {
  Client get client => widget.client;
  final _segundos = 0.obs;
  Timer? _reloj;

  // Al cambiar de pestaña no se reinicia el tiempo.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (client.authorized && !client.disconnected) _segundos.value++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      gFFI.serverModel.tabController.onSelected?.call(client.id.toString());
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  /// Quien está conectado no puede tocar estos botones a distancia: solo valen los de esta PC.
  VoidCallback _aMano(VoidCallback hacer) =>
      () => checkClickTime(client.id, hacer);

  void _aceptar() => gFFI.serverModel.sendLoginResponse(client, true);

  void _cortar() => bind.cmCloseConnection(connId: client.id);

  void _elevar() {
    gFFI.serverModel.setShowElevation(false);
    bind.cmElevatePortable(connId: client.id);
  }

  Future<void> _cerrar() async {
    await bind.cmRemoveDisconnectedConnection(connId: client.id);
    if (await bind.cmGetClientsLength() == 0) windowManager.close();
  }

  Widget _extra(String texto, VoidCallback hacer) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Boton(texto, alto: 40, margen: 8, alTocar: _aMano(hacer)));

  Permiso _permiso(String nombre, String clave, bool encendido,
          void Function(bool) anotar) =>
      Permiso(
          nombre,
          encendido,
          bind.mainGetBuildinOption(
                      key: kOptionEnablePermChangeInAcceptWindow) ==
                  'N'
              ? null
              : (si) => checkClickTime(client.id, () {
                    bind.cmSwitchPermission(
                        connId: client.id, name: clave, enabled: si);
                    if (mounted) setState(() => anotar(si));
                  }));

  List<Permiso> get _permisos {
    if (client.disconnected) return const [];
    final sonido =
        _permiso('Sonido', 'audio', client.audio, (si) => client.audio = si);
    return switch (client.type_()) {
      ClientType.remote => [
          _permiso('Mouse y teclado', 'keyboard', client.keyboard,
              (si) => client.keyboard = si),
          _permiso('Copiar y pegar', 'clipboard', client.clipboard,
              (si) => client.clipboard = si),
          sonido,
          _permiso('Archivos', 'file', client.file, (si) => client.file = si),
        ],
      ClientType.camera => [sonido],
      _ => const [],
    };
  }

  /// 03:12, y 1 hora después 01:03:12.
  String get _tiempo {
    final t = formatDurationToTime(Duration(seconds: _segundos.value));
    return t.startsWith('00:') ? t.substring(3) : t;
  }

  String get _estado {
    if (client.disconnected) return 'Desconectado';
    return switch (client.type_()) {
      ClientType.remote => 'Conectado',
      ClientType.file => 'Pasando archivos',
      ClientType.camera => 'Viendo la cámara',
      ClientType.terminal => 'Usando la terminal',
      ClientType.portForward => 'Conexión a ${client.portForward}',
    };
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final model = gFFI.serverModel;
    final puedeElevar = client.type_() == ClientType.remote &&
        model.showElevation &&
        bind.cmCanElevate();
    if (!client.authorized && !client.disconnected) {
      final puedeAceptar = model.approveMode != 'password';
      return PantallaPedido(
          nombre: client.name,
          id: client.peerId,
          alAceptar: puedeAceptar
              ? _aMano(() {
                  _aceptar();
                  windowManager.minimize();
                })
              : null,
          alRechazar: _aMano(_cortar),
          extras: [
            if (puedeAceptar && puedeElevar)
              _extra(translate('Accept and Elevate'), () {
                _aceptar();
                _elevar();
                windowManager.minimize();
              }),
          ]);
    }
    final archivos = client.type_() == ClientType.file;
    final conChat = client.authorized &&
        !client.disconnected &&
        (archivos ||
            client.type_() == ClientType.remote ||
            client.type_() == ClientType.camera);
    return PantallaConexion(
        nombre: client.name,
        id: client.peerId,
        estado: _estado,
        tiempo: client.authorized ? Obx(() => Text(_tiempo)) : null,
        terminada: client.disconnected,
        permisos: _permisos,
        textoChat: archivos ? 'Detalle' : 'Chat',
        alChat: !conChat
            ? null
            : _aMano(() => archivos
                ? gFFI.chatModel.toggleCMFilePage()
                : gFFI.chatModel
                    .toggleCMChatPage(MessageKey(client.peerId, client.id))),
        alCortar: _aMano(client.disconnected ? _cerrar : _cortar),
        extras: client.disconnected
            ? const []
            : [
                if (client.incomingVoiceCall)
                  Row(children: [
                    Expanded(
                        child: _extra(
                            'Atender',
                            () => bind.cmHandleIncomingVoiceCall(
                                id: client.id, accept: true))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _extra(
                            'No atender',
                            () => bind.cmHandleIncomingVoiceCall(
                                id: client.id, accept: false))),
                  ]),
                if (client.inVoiceCall)
                  _extra('Terminar la llamada',
                      () => bind.cmCloseVoiceCall(id: client.id)),
                if (client.fromSwitch)
                  _extra(translate('Switch Sides'),
                      () => bind.cmSwitchBack(connId: client.id)),
                if (puedeElevar)
                  _extra(translate('Elevate'), () {
                    _elevar();
                    windowManager.minimize();
                  }),
              ]);
  }
}
