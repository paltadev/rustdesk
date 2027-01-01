// Pantallas de la versión para el cliente (también las usa el técnico en «Datos de esta PC»).
import 'dart:async';

import 'package:flutter/material.dart';

import 'tema.dart';

/// Barra de abajo de la pantalla principal.
class _Pie extends StatelessWidget {
  final VoidCallback alVerAyuda;
  final VoidCallback alVerAjustes;
  const _Pie({required this.alVerAyuda, required this.alVerAjustes});

  @override
  Widget build(BuildContext context) => Container(
      color: context.palta.superficie,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Enlace('Cómo funciona', icono: Trazo.ayuda, alTocar: alVerAyuda),
        Enlace('Ajustes', icono: Trazo.ajustes, alTocar: alVerAjustes),
      ]));
}

/// Contenido que se desplaza si hace falta, con el pie siempre abajo.
class _ConPie extends StatelessWidget {
  final Widget child;
  final Widget pie;
  final EdgeInsets margen;
  const _ConPie(
      {required this.child,
      required this.pie,
      this.margen = const EdgeInsets.fromLTRB(28, 22, 28, 16)});

  @override
  Widget build(BuildContext context) => ColoredBox(
      color: context.palta.fondo,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            child: LayoutBuilder(
                builder: (context, medida) => SingleChildScrollView(
                    child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: medida.maxHeight),
                        child: Padding(padding: margen, child: child))))),
        pie,
      ]));
}

/// Aviso con un botón, arriba de todo (por ejemplo, si falta instalarlo).
class Aviso extends StatelessWidget {
  final String texto;
  final String? boton;
  final VoidCallback? alTocar;
  const Aviso(this.texto, {super.key, this.boton, this.alTocar});

  @override
  Widget build(BuildContext context) => Container(
      constraints: const BoxConstraints(minHeight: 52),
      decoration: BoxDecoration(
          color: Palta.amarillo, borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
      child: Row(children: [
        Expanded(child: Text(texto, style: Palta.claro.texto(14, alto: 1.4))),
        if (boton != null)
          Tocable(
              alTocar: alTocar,
              child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(boton!,
                      style: Palta.claro.texto(14, peso: FontWeight.w600)))),
      ]));
}

/// Recuadro verde con el ID y la contraseña.
class DatosDeAcceso extends StatefulWidget {
  final String id;

  /// Vacía cuando no se usa la de un solo uso (se eligió solo la fija, o solo aceptar a mano).
  final String clave;
  final VoidCallback alRenovar;
  final VoidCallback alVerDetalle;

  /// Copia los dos datos al portapapeles.
  final VoidCallback alCopiar;
  const DatosDeAcceso(
      {super.key,
      required this.id,
      required this.clave,
      required this.alRenovar,
      required this.alVerDetalle,
      required this.alCopiar});

  @override
  State<DatosDeAcceso> createState() => _DatosDeAccesoState();
}

class _DatosDeAccesoState extends State<DatosDeAcceso> {
  Timer? _copiado;

  @override
  void didUpdateWidget(DatosDeAcceso anterior) {
    super.didUpdateWidget(anterior);
    // Lo copiado ya no sirve: el botón deja de decir «Copiados».
    if (anterior.clave != widget.clave) _copiado?.cancel();
  }

  @override
  void dispose() {
    _copiado?.cancel();
    super.dispose();
  }

  void _copiar() {
    widget.alCopiar();
    _copiado?.cancel();
    setState(() => _copiado = Timer(const Duration(milliseconds: 2500), () {
          if (mounted) setState(() {});
        }));
  }

  Widget _dato(String valor) => Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SelectableText(valor,
              maxLines: 1,
              style: Palta.claro.texto(44,
                  peso: FontWeight.w600, alto: 1.15, cifras: Palta.numeros))));

  @override
  Widget build(BuildContext context) {
    final etiqueta = Palta.claro.texto(15, peso: FontWeight.w500);
    final copiado = _copiado?.isActive ?? false;
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              decoration: BoxDecoration(
                  color: Palta.verde, borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.fromLTRB(22, 18, 14, 18),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('ID', style: etiqueta),
                    _dato(idAgrupado(widget.id)),
                    if (widget.clave.isNotEmpty) ...[
                      Container(
                          height: 1,
                          margin: const EdgeInsets.only(top: 14, bottom: 4),
                          color: Palta.claro.tinta.withOpacity(0.22)),
                      Row(children: [
                        Flexible(
                            child: Text('Contraseña de un solo uso',
                                style: etiqueta)),
                        Tocable(
                            alTocar: widget.alVerDetalle,
                            ayuda: 'Qué es la contraseña de un solo uso',
                            child: SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(
                                    child: Icono(Trazo.info,
                                        color: Palta.claro.tinta)))),
                      ]),
                      Transform.translate(
                          offset: const Offset(0, -8),
                          child: Row(children: [
                            Expanded(child: _dato(idAgrupado(widget.clave))),
                            Tocable(
                                alTocar: widget.alRenovar,
                                radio: 10,
                                ayuda: 'Cambiar la contraseña',
                                child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: Center(
                                        child: Icono(Trazo.renovar,
                                            color: Palta.claro.tinta)))),
                          ])),
                    ],
                  ])),
          const SizedBox(height: 16),
          Semantics(
              liveRegion: true,
              child: Boton(
                  copiado
                      ? 'Copiados'
                      : widget.clave.isEmpty
                          ? 'Copiar el ID'
                          : 'Copiar los datos',
                  icono: Trazo.copiar,
                  principal: true,
                  alTocar: _copiar)),
        ]);
  }
}

class PantallaPrincipal extends StatelessWidget {
  final Widget datos;
  final Widget? aviso;
  final VoidCallback alVerAyuda;
  final VoidCallback alVerAjustes;
  const PantallaPrincipal(
      {super.key,
      required this.datos,
      this.aviso,
      required this.alVerAyuda,
      required this.alVerAjustes});

  @override
  Widget build(BuildContext context) => _ConPie(
      margen: const EdgeInsets.fromLTRB(28, 22, 28, 18),
      pie: _Pie(alVerAyuda: alVerAyuda, alVerAjustes: alVerAjustes),
      child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (aviso != null) ...[
                aviso!,
                const SizedBox(height: 14),
              ],
              Semantics(
                  header: true,
                  child: Text('Pasale estos datos a tu técnico de Palta PC',
                      style: context.palta.titulo)),
              const SizedBox(height: 8),
              Text('Quien tiene estos datos puede acceder a tu PC.',
                  style: context.palta.parrafo),
            ]),
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: datos),
            Row(children: [
              Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                      color: context.palta.activo, shape: BoxShape.circle)),
              const SizedBox(width: 9),
              Text('Listo para conectarse', style: context.palta.texto(14)),
            ]),
          ]));
}

/// Pantalla principal cuando no hay datos para mostrar: un cartel, un botón y una aclaración.
class PantallaEstado extends StatelessWidget {
  final Trazo icono;
  final String titulo;
  final String texto;

  /// Hay alguien conectado: el cartel va en amarillo.
  final bool activa;
  final Widget? boton;
  final String? aclaracion;
  final VoidCallback alVerAyuda;
  final VoidCallback alVerAjustes;
  const PantallaEstado(
      {super.key,
      required this.icono,
      required this.titulo,
      required this.texto,
      this.activa = false,
      this.boton,
      this.aclaracion,
      required this.alVerAyuda,
      required this.alVerAjustes});

  const PantallaEstado.preparando(
      {super.key, required this.alVerAyuda, required this.alVerAjustes})
      : icono = Trazo.reloj,
        titulo = 'Preparando la conexión',
        texto = 'En unos segundos vas a ver el ID y la contraseña.',
        activa = false,
        boton = null,
        aclaracion = null;

  PantallaEstado.sinInternet(
      {super.key,
      required VoidCallback alReintentar,
      required this.alVerAyuda,
      required this.alVerAjustes})
      : icono = Trazo.sinRed,
        titulo = 'No hay conexión a internet',
        texto = 'Revisá el Wi-Fi o el cable de red.',
        activa = false,
        boton = Boton('Probar de nuevo',
            icono: Trazo.renovar, principal: true, alTocar: alReintentar),
        aclaracion =
            'Si sigue sin funcionar, probá reiniciar el router o escribinos por WhatsApp.';

  PantallaEstado.apagado(
      {super.key,
      required VoidCallback alPrender,
      required this.alVerAyuda,
      required this.alVerAjustes})
      : icono = Trazo.equipo,
        titulo = 'El acceso remoto está apagado',
        texto = 'Mientras esté apagado, nadie puede conectarse a esta PC.',
        activa = false,
        boton = Boton('Prender', principal: true, alTocar: alPrender),
        aclaracion = null;

  PantallaEstado.conectado(
      {super.key,
      required VoidCallback alCortar,
      required this.alVerAyuda,
      required this.alVerAjustes})
      : icono = Trazo.ojo,
        titulo = 'Conexión activa',
        texto =
            'Podés ver todo lo que hacemos. Si necesitás la compu, avisanos o cortá la conexión.',
        activa = true,
        boton = Boton('Cortar la conexión', alTocar: alCortar),
        aclaracion = null;

  @override
  Widget build(BuildContext context) {
    final cartel = activa ? Palta.claro : context.palta;
    return _ConPie(
        pie: _Pie(alVerAyuda: alVerAyuda, alVerAjustes: alVerAjustes),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(
              liveRegion: true,
              child: Container(
                  decoration: BoxDecoration(
                      color: activa ? Palta.amarillo : cartel.gris,
                      borderRadius: BorderRadius.circular(14)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icono(icono, tamano: 28, color: cartel.tinta),
                        const SizedBox(height: 12),
                        Text(titulo,
                            style: cartel.texto(22,
                                peso: FontWeight.w600, alto: 1.25)),
                        const SizedBox(height: 12),
                        Text(texto, style: cartel.texto(15, alto: 1.5)),
                      ]))),
          if (boton != null) ...[const SizedBox(height: 20), boton!],
          if (aclaracion != null) ...[
            const SizedBox(height: 20),
            Text(aclaracion!, style: context.palta.parrafo)
          ],
        ]));
  }
}

class _Apartado extends StatelessWidget {
  final String titulo;
  final String texto;
  const _Apartado(this.titulo, this.texto);

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: context.palta.texto(15, peso: FontWeight.w600)),
        const SizedBox(height: 3),
        Text(texto, style: context.palta.parrafo),
      ]);
}

class PantallaDetalleClave extends StatelessWidget {
  final VoidCallback alVolver;
  final VoidCallback alConfigurarFija;
  const PantallaDetalleClave(
      {super.key, required this.alVolver, required this.alConfigurarFija});

  @override
  Widget build(BuildContext context) => Pagina(
          alVolver: alVolver,
          titulo: 'Contraseña de un solo uso',
          children: [
            const _Apartado('Sirve para una sola conexión',
                'Apenas alguien entra, cambia sola. La anterior deja de servir. También cambia al reiniciar el equipo.'),
            const _Apartado('Si más adelante necesitás ayuda de nuevo',
                'Abrí el programa y pasanos la contraseña que muestre en ese momento.'),
            const _Apartado('Si querés que tengamos acceso directo',
                'Se puede configurar una contraseña fija, así no hace falta que nos pases los datos cada vez.'),
            Boton('Configurar una contraseña fija', alTocar: alConfigurarFija),
          ]);
}

class PantallaComoFunciona extends StatelessWidget {
  final VoidCallback alVolver;
  const PantallaComoFunciona({super.key, required this.alVolver});

  @override
  Widget build(BuildContext context) =>
      Pagina(alVolver: alVolver, titulo: 'Cómo funciona', children: const [
        _Apartado('¿Quién puede entrar?',
            'Solo quien tenga el ID y la contraseña. Dáselos únicamente a Palta PC.'),
        _Apartado('¿Puedo ver lo que hacen?',
            'Sí. Ves todo en tu pantalla y podés cortar cuando quieras.'),
        _Apartado('¿Pueden volver a entrar después?',
            'No con la misma contraseña: cambia sola cada vez que alguien entra. Solo si configuraste una contraseña fija.'),
        _Apartado('¿Tengo que quedarme?',
            'No hace falta. Dejá la compu prendida y con internet.'),
      ]);
}

/// Pie de los ajustes, igual en las dos versiones.
class PieVersion extends StatelessWidget {
  final String version;
  const PieVersion(this.version, {super.key});

  @override
  Widget build(BuildContext context) => Text(
      'Versión $version. Con tecnología de RustDesk, software libre.',
      style:
          context.palta.texto(13, color: context.palta.secundario, alto: 1.5));
}

const _flecha = Icono(Trazo.seguir, tamano: 18);

class FilaAvanzadas extends StatelessWidget {
  final VoidCallback alTocar;
  const FilaAvanzadas({super.key, required this.alTocar});

  @override
  Widget build(BuildContext context) => Fila('Opciones avanzadas',
      detalle: 'Permisos, pantalla, sonido y red.',
      derecha: _flecha,
      alTocar: alTocar);
}

class FilaInicioWindows extends StatelessWidget {
  final bool encendido;
  final VoidCallback alTocar;
  const FilaInicioWindows(
      {super.key, required this.encendido, required this.alTocar});

  @override
  Widget build(BuildContext context) =>
      Fila('Iniciar Palta PC Remoto con Windows',
          encendido: encendido,
          derecha: Interruptor(encendido),
          alTocar: alTocar);
}

class PantallaAjustes extends StatelessWidget {
  /// `null` si no corresponde (no está instalado o no es Windows).
  final bool? inicioConWindows;
  final bool claveFija;
  final String version;
  final VoidCallback alVolver;
  final VoidCallback alCambiarInicio;
  final VoidCallback alVerClaveFija;
  final VoidCallback alVerAvanzadas;

  /// Si hay una versión nueva esperando, para instalarla sin esperar.
  final VoidCallback? alActualizar;
  const PantallaAjustes(
      {super.key,
      required this.inicioConWindows,
      required this.claveFija,
      required this.version,
      required this.alVolver,
      required this.alCambiarInicio,
      required this.alVerClaveFija,
      required this.alVerAvanzadas,
      this.alActualizar});

  @override
  Widget build(BuildContext context) => Pagina(
          alVolver: alVolver,
          titulo: 'Ajustes',
          separacion: 0,
          pie: PieVersion(version),
          children: [
            const SizedBox(height: 6),
            if (inicioConWindows != null)
              FilaInicioWindows(
                  encendido: inicioConWindows!, alTocar: alCambiarInicio),
            Fila('Contraseña fija',
                detalle: claveFija ? 'Configurada' : 'Sin configurar',
                derecha: _flecha,
                alTocar: alVerClaveFija),
            Fila('Actualizaciones',
                detalle: 'Se instalan automáticamente.',
                derecha: alActualizar == null
                    ? Text('Al día', style: context.palta.detalle)
                    : Enlace('Actualizar ahora', alTocar: alActualizar)),
            FilaAvanzadas(alTocar: alVerAvanzadas),
          ]);
}

/// Mínimo 8 caracteres, con letras y números. Devuelve el error, o `null` si está bien.
String? errorEnClaveFija(String clave) {
  if (clave.length < 8) return 'Tiene que tener al menos 8 caracteres.';
  if (!RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(clave) ||
      !RegExp(r'[0-9]').hasMatch(clave)) {
    return 'Tiene que tener letras y números.';
  }
  return null;
}

class PantallaClaveFija extends StatefulWidget {
  final bool configurada;
  final String volverA;
  final VoidCallback alVolver;

  /// Guarda la contraseña (vacía = la saca). Devuelve si pudo.
  final Future<bool> Function(String) alGuardar;
  const PantallaClaveFija(
      {super.key,
      required this.configurada,
      this.volverA = 'Ajustes',
      required this.alVolver,
      required this.alGuardar});

  @override
  State<PantallaClaveFija> createState() => _PantallaClaveFijaState();
}

class _PantallaClaveFijaState extends State<PantallaClaveFija> {
  final _nueva = TextEditingController();
  final _repetida = TextEditingController();
  String? _errorNueva;
  String? _errorRepetida;
  bool _guardando = false;

  @override
  void dispose() {
    _nueva.dispose();
    _repetida.dispose();
    super.dispose();
  }

  Future<void> _aplicar(String clave) async {
    setState(() => _guardando = true);
    final listo = await widget.alGuardar(clave);
    if (!mounted) return;
    setState(() {
      _guardando = false;
      if (!listo) _errorNueva = 'No se pudo guardar. Probá de nuevo.';
    });
    if (listo) widget.alVolver();
  }

  void _guardar() {
    final clave = _nueva.text.trim();
    setState(() {
      _errorNueva = errorEnClaveFija(clave);
      _errorRepetida = _errorNueva == null && _repetida.text.trim() != clave
          ? 'No es igual a la de arriba.'
          : null;
    });
    if (_errorNueva == null && _errorRepetida == null) _aplicar(clave);
  }

  @override
  Widget build(BuildContext context) => Pagina(
          volverA: widget.volverA,
          alVolver: widget.alVolver,
          titulo: 'Contraseña fija',
          children: [
            Text(
                'Con ella Palta PC puede entrar cuando haga falta, sin pedirte los datos. Pasásela solo a tu técnico.',
                style: context.palta.parrafo),
            Campo(
                etiqueta: 'Contraseña nueva',
                control: _nueva,
                oculto: true,
                foco: true,
                error: _errorNueva,
                alCambiar: (_) => setState(() => _errorNueva = null),
                aclaracion: 'Mínimo 8 caracteres, con letras y números.'),
            Campo(
                etiqueta: 'Repetila',
                control: _repetida,
                oculto: true,
                error: _errorRepetida,
                alCambiar: (_) => setState(() => _errorRepetida = null),
                alEnviar: _guardando ? null : _guardar),
            Row(children: [
              if (widget.configurada) ...[
                Expanded(
                    child: Boton('Sacar la contraseña',
                        alTocar: _guardando ? null : () => _aplicar(''))),
                const SizedBox(width: 10),
              ],
              Expanded(
                  child: Boton('Guardar',
                      principal: true, alTocar: _guardando ? null : _guardar)),
            ]),
            Text('La podés cambiar o sacar cuando quieras, en Ajustes.',
                style: context.palta.parrafo),
          ]);
}
