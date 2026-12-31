// Ventana principal de la versión para el cliente.
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common.dart';
import '../models/state_model.dart';
import 'estado.dart';
import 'pantallas_cliente.dart';

enum _Pagina { principal, detalle, comoFunciona, ajustes, claveFija }

class InicioCliente extends StatefulWidget {
  final String errorDelSistema;
  const InicioCliente({super.key, required this.errorDelSistema});

  @override
  State<InicioCliente> createState() => _InicioClienteState();
}

class _InicioClienteState extends State<InicioCliente> with EstadoDeAcceso {
  _Pagina _pagina = _Pagina.principal;

  /// Desde dónde se entró a la contraseña fija, para volver ahí.
  _Pagina _antes = _Pagina.ajustes;

  @override
  void cadaSegundo() {
    if (_pagina == _Pagina.ajustes) leerInicioConWindows();
  }

  void _ir(_Pagina pagina) {
    if (pagina == _Pagina.claveFija) _antes = _pagina;
    if (pagina == _Pagina.ajustes) {
      leerInicioConWindows();
      leerClaveFija();
    }
    setState(() => _pagina = pagina);
  }

  void _principal() => _ir(_Pagina.principal);
  void _ayuda() => _ir(_Pagina.comoFunciona);
  void _ajustes() => _ir(_Pagina.ajustes);

  @override
  Widget build(BuildContext context) => switch (_pagina) {
        _Pagina.principal => AnimatedBuilder(
            animation: gFFI.serverModel, builder: (_, __) => _inicio()),
        _Pagina.detalle => PantallaDetalleClave(
            alVolver: _principal,
            alConfigurarFija: () => _ir(_Pagina.claveFija)),
        _Pagina.comoFunciona => PantallaComoFunciona(alVolver: _principal),
        _Pagina.ajustes => Obx(() {
            stateGlobal.updateUrl.value;
            return PantallaAjustes(
                inicioConWindows: inicioConWindows,
                claveFija: claveFija,
                version: versionPalta,
                alVolver: _principal,
                alCambiarInicio: cambiarInicioConWindows,
                alVerClaveFija: () => _ir(_Pagina.claveFija),
                alVerAvanzadas: verAvanzadas,
                alActualizar: actualizarAhora);
          }),
        _Pagina.claveFija => PantallaClaveFija(
            configurada: claveFija,
            volverA: _antes == _Pagina.ajustes ? 'Ajustes' : 'Volver',
            alVolver: () => _ir(_antes),
            alGuardar: guardarClaveFija),
      };

  Widget _inicio() => switch (conexion) {
        Conexion.lista when hayDatos => PantallaPrincipal(
            datos: datosDeAcceso(alVerDetalle: () => _ir(_Pagina.detalle)),
            aviso: aviso(widget.errorDelSistema),
            alVerAyuda: _ayuda,
            alVerAjustes: _ajustes),
        Conexion.lista ||
        Conexion.preparando =>
          PantallaEstado.preparando(alVerAyuda: _ayuda, alVerAjustes: _ajustes),
        Conexion.sinInternet => PantallaEstado.sinInternet(
            alReintentar: reintentar,
            alVerAyuda: _ayuda,
            alVerAjustes: _ajustes),
        Conexion.apagada => PantallaEstado.apagado(
            alPrender: prender, alVerAyuda: _ayuda, alVerAjustes: _ajustes),
        Conexion.activa => PantallaEstado.conectado(
            alCortar: cortar, alVerAyuda: _ayuda, alVerAjustes: _ajustes),
      };
}
