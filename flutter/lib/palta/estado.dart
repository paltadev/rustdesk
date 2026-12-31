// Lo que comparten la pantalla del cliente y la del técnico: el estado de la conexión,
// los datos de acceso y las órdenes que van a la parte interna del programa.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:window_size/window_size.dart' as window_size;

import '../common.dart';
import '../consts.dart';
import '../desktop/pages/desktop_tab_page.dart';
import '../desktop/widgets/update_progress.dart';
import '../models/platform_model.dart';
import '../models/server_model.dart';
import '../models/state_model.dart';
import '../utils/multi_window_manager.dart';
import 'pantallas_cliente.dart';
import 'tema.dart';

const nombreCliente = 'Palta PC Remoto';
const nombreTecnico = 'Palta PC Remoto Técnico';
const altoBarraPrincipal = 40.0;

String get nombreDeEstaVersion =>
    bind.isIncomingOnly() ? nombreCliente : nombreTecnico;

/// Medida de la ventana del cliente, más chica si no entra en la pantalla.
Future<Size> medidaVentanaCliente() async {
  // Windows cuenta como parte de la ventana un borde que no se ve.
  var medida = Size(480 + (isWindows ? 11 : 2), 600 + 10);
  try {
    final pantalla = await window_size.getCurrentScreen();
    if (pantalla != null) {
      final escala = isWindows ? pantalla.scaleFactor : 1.0;
      final libre = pantalla.visibleFrame.size / escala;
      medida = Size(
          min(medida.width, libre.width), min(medida.height, libre.height));
    }
  } catch (e) {
    debugPrint('No se pudo medir la pantalla: $e');
  }
  return medida;
}

enum Conexion { preparando, lista, sinInternet, apagada, activa }

mixin EstadoDeAcceso<T extends StatefulWidget> on State<T> {
  Conexion conexion = Conexion.preparando;
  bool claveFija = false;

  /// `null` si no corresponde: no está instalado o no es Windows.
  bool? inicioConWindows;

  /// No se llama «version» a secas: así se llama la de RustDesk, que es otra.
  late final String versionPalta = bind.mainGetCommonSync(key: 'palta-version');

  Timer? _reloj;
  DateTime? _ultimaVezLista;
  DateTime _noListaDesde = DateTime.now();
  DateTime? _ultimaPrueba;
  bool _probando = false;
  bool _hayInternet = true;

  /// Se llama una vez por segundo.
  void cadaSegundo() {}

  @override
  void initState() {
    super.initState();
    _reloj = periodic_immediate(const Duration(seconds: 1), () async {
      await _mirarConexion();
      if (mounted) cadaSegundo();
    });
    leerClaveFija();
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _mirarConexion() async {
    final estado =
        jsonDecode(await bind.mainGetConnectStatus()) as Map<String, dynamic>;
    // Otras partes del programa (los ajustes, la barra) leen estos dos valores.
    stateGlobal.svcStatus.value = switch (estado['status_num']) {
      1 => SvcStatus.ready,
      0 => SvcStatus.connecting,
      _ => SvcStatus.notReady,
    };
    stateGlobal.videoConnCount.value = estado['video_conn_count'] as int? ?? 0;
    if (!mounted) return;

    final ahora = DateTime.now();
    if (stateGlobal.svcStatus.value == SvcStatus.ready) {
      _ultimaVezLista = ahora;
      _hayInternet = true;
    } else if (_ultimaVezLista != null &&
        ahora.difference(_ultimaVezLista!) < const Duration(seconds: 2)) {
      _noListaDesde = ahora;
    }
    final Conexion nueva;
    if (stateGlobal.videoConnCount.value > 0) {
      nueva = Conexion.activa;
    } else if (mainGetBoolOptionSync(kOptionStopService)) {
      nueva = Conexion.apagada;
      _noListaDesde = ahora;
    } else if (_ultimaVezLista != null &&
        // Un corte de unos segundos no cambia la pantalla.
        ahora.difference(_ultimaVezLista!) < const Duration(seconds: 6)) {
      nueva = Conexion.lista;
    } else {
      if (ahora.difference(_noListaDesde) > const Duration(seconds: 10)) {
        _probarInternet(ahora);
      }
      nueva = _hayInternet ? Conexion.preparando : Conexion.sinInternet;
    }
    if (nueva != conexion) setState(() => conexion = nueva);
  }

  /// Sin internet = no se llega ni a nuestro servidor ni a GitHub.
  Future<void> _probarInternet(DateTime ahora) async {
    if (_probando ||
        (_ultimaPrueba != null &&
            ahora.difference(_ultimaPrueba!) < const Duration(seconds: 5))) {
      return;
    }
    _probando = true;
    var llega = false;
    for (final sitio in ['remoto.paltapc.com', 'github.com']) {
      try {
        (await Socket.connect(sitio, 443, timeout: const Duration(seconds: 4)))
            .destroy();
        llega = true;
        break;
      } catch (_) {}
    }
    _hayInternet = llega;
    _ultimaPrueba = DateTime.now();
    _probando = false;
  }

  void reintentar() {
    bind.mainSetCommon(key: 'palta-reintentar', value: '');
    _hayInternet = true;
    _ultimaPrueba = null;
    _noListaDesde = DateTime.now();
    setState(() => conexion = Conexion.preparando);
  }

  void cortar() => bind.mainSetCommon(key: 'palta-cortar', value: '');

  void prender() => start_service(true);

  Future<void> leerClaveFija() async {
    final si =
        await bind.mainGetCommon(key: 'permanent-password-set') == 'true';
    if (mounted && si != claveFija) setState(() => claveFija = si);
  }

  Future<bool> guardarClaveFija(String clave) async {
    final listo =
        await bind.mainSetPermanentPasswordWithResult(password: clave);
    // Si solo se aceptaba la de un solo uso, la fija no serviría para entrar.
    if (listo &&
        clave.isNotEmpty &&
        gFFI.serverModel.verificationMethod == kUseTemporaryPassword) {
      await gFFI.serverModel.setVerificationMethod(kUseBothPasswords);
    }
    await leerClaveFija();
    return listo;
  }

  void leerInicioConWindows() {
    final valor = switch (bind.mainGetCommonSync(key: 'palta-inicio-windows')) {
      'true' => true,
      'false' => false,
      _ => null,
    };
    if (valor != inicioConWindows) setState(() => inicioConWindows = valor);
  }

  /// Windows pide permiso: el interruptor cambia recién cuando se acepta.
  void cambiarInicioConWindows() => bind.mainSetCommon(
      key: 'palta-inicio-windows', value: '${!(inicioConWindows ?? true)}');

  void verAvanzadas() => DesktopTabPage.onAddSetting();

  bool get _seActualizaSolo => isWindows && bind.mainIsInstalled();

  /// Para no esperar a la actualización automática. `null` si no hay ninguna.
  VoidCallback? get actualizarAhora {
    final url = stateGlobal.updateUrl.value;
    return url.isEmpty || !_seActualizaSolo ? null : () => handleUpdate(url);
  }

  /// Lo que hay que resolver para que el programa ande bien, de a uno.
  Widget? aviso(String errorDelSistema) {
    if (isWindows && !bind.isDisableInstallation()) {
      if (!bind.mainIsInstalled()) {
        return Aviso('El programa no está instalado en este equipo.',
            boton: 'Instalar', alTocar: () async {
          await rustDeskWinManager.closeAllSubWindows();
          bind.mainGotoInstall();
        });
      }
      if (bind.mainIsInstalledLowerVersion()) {
        return Aviso('En este equipo hay instalada una versión anterior.',
            boton: 'Actualizar', alTocar: () async {
          await rustDeskWinManager.closeAllSubWindows();
          bind.mainUpdateMe();
        });
      }
      if (!mainGetBoolOptionSync(kOptionStopService) &&
          !bind.mainIsInstalledDaemon(prompt: false)) {
        return Aviso('El acceso remoto no está instalado.', boton: 'Instalar',
            alTocar: () async {
          await rustDeskWinManager.closeAllSubWindows();
          await start_service(true);
        });
      }
    }
    if (errorDelSistema.isNotEmpty) return Aviso(translate(errorDelSistema));
    final url = stateGlobal.updateUrl.value;
    if (url.isNotEmpty && !_seActualizaSolo && !bind.isIncomingOnly()) {
      return Aviso('Hay una versión nueva: ${bind.mainGetNewVersion()}.',
          boton: 'Descargar', alTocar: () => launchUrl(Uri.parse(url)));
    }
    return null;
  }

  /// El recuadro verde, siempre al día.
  Widget datosDeAcceso({required VoidCallback alVerDetalle}) => AnimatedBuilder(
      animation: gFFI.serverModel,
      builder: (_, __) {
        final id = gFFI.serverModel.serverId.text;
        final clave = claveDeUnSoloUso;
        return DatosDeAcceso(
            id: id,
            clave: clave,
            alRenovar: () => bind.mainUpdateTemporaryPassword(),
            alVerDetalle: alVerDetalle,
            alCopiar: () => Clipboard.setData(ClipboardData(
                text: 'ID: ${idAgrupado(id)}'
                    '${clave.isEmpty ? '' : '\nContraseña: ${idAgrupado(clave)}'}')));
      });

  /// RustDesk pone «-» cuando no se usa la de un solo uso.
  String get claveDeUnSoloUso {
    final clave = gFFI.serverModel.serverPasswd.text;
    return clave == '-' ? '' : clave;
  }

  /// El ID y la contraseña tardan un instante en llegar del servicio.
  bool get hayDatos =>
      int.tryParse(gFFI.serverModel.serverId.text.replaceAll(' ', '')) !=
          null &&
      gFFI.serverModel.serverPasswd.text.isNotEmpty;
}
