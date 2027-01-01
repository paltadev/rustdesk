// La ventana chica que ve quien recibe la conexión: el pedido para aceptar y lo que se puede usar.
import 'package:flutter/material.dart';

import 'tema.dart';

class _QuienSeConecta extends StatelessWidget {
  final String nombre;
  final String id;
  const _QuienSeConecta(this.nombre, this.id);

  @override
  Widget build(BuildContext context) => Row(children: [
        const LogoEnCuadro(),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(nombre,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  context.palta.texto(17, peso: FontWeight.w600, alto: 1.25)),
          Text('ID ${idAgrupado(id)}',
              style: context.palta.texto(13,
                  color: context.palta.secundario, cifras: Palta.numeros)),
        ])),
      ]);
}

class PantallaPedido extends StatelessWidget {
  final String nombre;
  final String id;

  /// `null` si en esta PC solo se entra con contraseña.
  final VoidCallback? alAceptar;
  final VoidCallback alRechazar;
  final List<Widget> extras;
  const PantallaPedido(
      {super.key,
      required this.nombre,
      required this.id,
      required this.alAceptar,
      required this.alRechazar,
      this.extras = const []});

  @override
  Widget build(BuildContext context) => Container(
      color: context.palta.fondo,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _QuienSeConecta(nombre, id),
        const SizedBox(height: 18),
        Expanded(
            child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              Text('Quiere conectarse a este equipo',
                  style: context.palta.tituloChico),
              const SizedBox(height: 18),
              Text(
                  'Aceptá solo si estás hablando con nosotros en este momento.',
                  style: context.palta.parrafo),
            ]))),
        ...extras,
        if (alAceptar != null) ...[
          Boton('Aceptar', principal: true, alTocar: alAceptar),
          const SizedBox(height: 10),
        ],
        Boton('Rechazar', alTocar: alRechazar),
      ]));
}

/// Un permiso que el cliente puede prender y apagar durante la conexión.
class Permiso {
  final String nombre;
  final bool encendido;

  /// `null` si no se puede cambiar desde acá.
  final ValueChanged<bool>? alCambiar;
  const Permiso(this.nombre, this.encendido, this.alCambiar);
}

class PantallaConexion extends StatelessWidget {
  final String nombre;
  final String id;

  /// «Conectado», «Pasando archivos»…
  final String estado;
  final Widget? tiempo;
  final bool terminada;
  final List<Permiso> permisos;
  final String? textoChat;
  final VoidCallback? alChat;
  final VoidCallback alCortar;
  final List<Widget> extras;
  const PantallaConexion(
      {super.key,
      required this.nombre,
      required this.id,
      required this.estado,
      this.tiempo,
      this.terminada = false,
      required this.permisos,
      this.textoChat = 'Chat',
      this.alChat,
      required this.alCortar,
      this.extras = const []});

  @override
  Widget build(BuildContext context) => Container(
      color: context.palta.fondo,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _QuienSeConecta(nombre, id),
        const SizedBox(height: 14),
        Container(
            decoration: BoxDecoration(
                color: terminada ? context.palta.gris : Palta.amarillo,
                borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: DefaultTextStyle(
                style: (terminada ? context.palta : Palta.claro)
                    .texto(14, peso: FontWeight.w500, cifras: Palta.numeros),
                child: Row(children: [
                  Expanded(child: Text(estado)),
                  if (tiempo != null) tiempo!,
                ]))),
        const SizedBox(height: 14),
        Expanded(
            child: permisos.isEmpty
                ? const SizedBox()
                : SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                        Text('Lo que podemos usar',
                            style: context.palta
                                .texto(13, color: context.palta.secundario)),
                        const SizedBox(height: 2),
                        for (final p in permisos)
                          Tocable(
                              encendido: p.encendido,
                              alTocar: p.alCambiar == null
                                  ? null
                                  : () => p.alCambiar!(!p.encendido),
                              child: SizedBox(
                                  height: 44,
                                  child: Row(children: [
                                    Expanded(
                                        child: Text(p.nombre,
                                            style: context.palta.texto(14))),
                                    Interruptor(p.encendido),
                                  ]))),
                      ]))),
        ...extras,
        Row(children: [
          if (alChat != null) ...[
            Expanded(
                child: Boton(textoChat ?? '',
                    icono: Trazo.chat, margen: 8, alTocar: alChat)),
            const SizedBox(width: 8),
          ],
          Expanded(
              child: Boton(terminada ? 'Cerrar' : 'Cortar',
                  principal: true, margen: 8, alTocar: alCortar)),
        ]),
      ]));
}
