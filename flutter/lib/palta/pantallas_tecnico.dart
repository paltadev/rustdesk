// Pantallas de la versión para el técnico: conectarse a otras PC, favoritos y recientes.
import 'package:flutter/material.dart';

import 'pantallas_cliente.dart';
import 'tema.dart';

/// Una PC de los favoritos o de las recientes, lista para mostrar.
class Equipo {
  final String id;
  final String nombre;

  /// `null` si todavía no se sabe.
  final bool? enLinea;
  final bool favorito;
  const Equipo(
      {required this.id,
      this.nombre = '',
      this.enLinea,
      this.favorito = false});

  bool coincide(String busqueda) {
    final b = busqueda.toLowerCase().trim();
    return nombre.toLowerCase().contains(b) ||
        (b.replaceAll(' ', '').isNotEmpty &&
            id.contains(b.replaceAll(' ', '')));
  }
}

enum Lista { favoritos, recientes }

enum AccionEquipo { conectar, archivos, nombre, favorito }

class PantallaTecnico extends StatefulWidget {
  final TextEditingController id;
  final List<Equipo> favoritos;
  final List<Equipo> recientes;
  final void Function(String id) alConectar;
  final void Function(String id) alPasarArchivos;
  final VoidCallback alAgregar;
  final void Function(Equipo, AccionEquipo) alAccion;
  final VoidCallback alVerDatos;
  final VoidCallback alVerAjustes;

  /// Si falta, empieza en los favoritos, o en las recientes cuando no hay ninguno.
  final Lista? listaInicial;
  final Widget? aviso;
  const PantallaTecnico(
      {super.key,
      required this.id,
      required this.favoritos,
      required this.recientes,
      required this.alConectar,
      required this.alPasarArchivos,
      required this.alAgregar,
      required this.alAccion,
      required this.alVerDatos,
      required this.alVerAjustes,
      this.listaInicial,
      this.aviso});

  @override
  State<PantallaTecnico> createState() => _PantallaTecnicoState();
}

class _PantallaTecnicoState extends State<PantallaTecnico> {
  late Lista? _elegida = widget.listaInicial;
  Lista get _lista =>
      _elegida ??
      (widget.favoritos.isEmpty ? Lista.recientes : Lista.favoritos);
  final _busqueda = TextEditingController();
  bool _buscando = false;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  void _conId(void Function(String) hacer) {
    final id = widget.id.text.replaceAll(' ', '');
    if (id.isNotEmpty) hacer(id);
  }

  Widget _solapa(String texto, Lista lista) {
    final elegida = _lista == lista;
    return Semantics(
        selected: elegida,
        child: Tocable(
            alTocar: () => setState(() => _elegida = lista),
            radio: 10,
            fondo: elegida ? context.palta.elegido : Colors.transparent,
            child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                child: Text(texto,
                    style: context.palta.texto(14,
                        peso: FontWeight.w500,
                        color: elegida
                            ? context.palta.tinta
                            : context.palta.secundario)))));
  }

  Widget _vacio(String texto, [String? boton, VoidCallback? alTocar]) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(texto,
                textAlign: TextAlign.center, style: context.palta.parrafo)),
        if (boton != null) ...[
          const SizedBox(height: 14),
          Boton(boton, alTocar: alTocar)
        ],
      ]));

  Widget _contenido(List<Equipo> equipos) {
    if (equipos.isEmpty) {
      if (_buscando && _busqueda.text.trim().isNotEmpty) {
        return _vacio('No hay ninguna PC que coincida.');
      }
      if (_lista == Lista.recientes) {
        return _vacio('Acá van a aparecer las PC a las que te conectes.');
      }
      return _vacio(
          'Todavía no hay ningún favorito.', 'Agregar PC', widget.alAgregar);
    }
    return GridView.builder(
        padding: const EdgeInsets.only(bottom: 16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 440,
            mainAxisExtent: 62,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10),
        itemCount: equipos.length,
        itemBuilder: (_, i) => _TarjetaEquipo(equipos[i],
            reciente: _lista == Lista.recientes,
            alConectar: () => widget.alConectar(equipos[i].id),
            alAccion: (accion) {
              // Con el primer favorito no se cambia de lista sola.
              _elegida = _lista;
              widget.alAccion(equipos[i], accion);
            }));
  }

  @override
  Widget build(BuildContext context) {
    final todos =
        _lista == Lista.favoritos ? widget.favoritos : widget.recientes;
    final equipos = _buscando
        ? todos.where((e) => e.coincide(_busqueda.text)).toList()
        : todos;
    return ColoredBox(
        color: context.palta.fondo,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.aviso != null) ...[
                          widget.aviso!,
                          const SizedBox(height: 14)
                        ],
                        Text('Conectarme a otra PC',
                            style:
                                context.palta.texto(20, peso: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(
                              child: Campo(
                                  control: widget.id,
                                  ejemplo: 'ID de la otra compu',
                                  alto: 52,
                                  tamano: 20,
                                  foco: true,
                                  alEnviar: () => _conId(widget.alConectar))),
                          const SizedBox(width: 10),
                          Boton('Conectar',
                              principal: true,
                              alto: 52,
                              margen: 26,
                              alTocar: () => _conId(widget.alConectar)),
                          const SizedBox(width: 10),
                          Boton('Pasar archivos',
                              alto: 52,
                              alTocar: () => _conId(widget.alPasarArchivos)),
                        ]),
                        const SizedBox(height: 16),
                        Row(children: [
                          _solapa('Favoritos', Lista.favoritos),
                          const SizedBox(width: 4),
                          _solapa('Recientes', Lista.recientes),
                          const SizedBox(width: 12),
                          Expanded(
                              child: _buscando
                                  ? Campo(
                                      control: _busqueda,
                                      ejemplo: 'Nombre o ID',
                                      alto: 40,
                                      tamano: 14,
                                      foco: true,
                                      alCambiar: (_) => setState(() {}))
                                  : const SizedBox()),
                          Tocable(
                              alTocar: () => setState(() {
                                    _buscando = !_buscando;
                                    _busqueda.clear();
                                  }),
                              ayuda:
                                  _buscando ? 'Cerrar la búsqueda' : 'Buscar',
                              child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                      child: _buscando
                                          ? Icon(Icons.close,
                                              size: 20,
                                              color: context.palta.tinta)
                                          : const Icono(Trazo.buscar)))),
                          if (_lista == Lista.favoritos)
                            Enlace('Agregar PC',
                                icono: Trazo.mas, alTocar: widget.alAgregar),
                        ]),
                        const SizedBox(height: 16),
                        Expanded(child: _contenido(equipos)),
                      ]))),
          Container(
              color: context.palta.superficie,
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 4),
              child: Row(children: [
                const Spacer(),
                Enlace('Datos de esta PC',
                    icono: Trazo.equipo, alTocar: widget.alVerDatos),
                const SizedBox(width: 8),
                Enlace('Ajustes',
                    icono: Trazo.ajustes, alTocar: widget.alVerAjustes),
              ])),
        ]));
  }
}

class _TarjetaEquipo extends StatelessWidget {
  final Equipo equipo;
  final bool reciente;
  final VoidCallback alConectar;
  final void Function(AccionEquipo) alAccion;
  const _TarjetaEquipo(this.equipo,
      {required this.reciente,
      required this.alConectar,
      required this.alAccion});

  Future<void> _menu(BuildContext context, TapDownDetails toque) async {
    final p = toque.globalPosition;
    PopupMenuItem<AccionEquipo> item(AccionEquipo a, String texto) =>
        PopupMenuItem(
            value: a,
            height: 40,
            child: Text(texto, style: context.palta.texto(14)));
    final accion = await showMenu<AccionEquipo>(
        context: context,
        color: context.palta.elevado,
        position: RelativeRect.fromLTRB(p.dx, p.dy, p.dx, p.dy),
        items: [
          item(AccionEquipo.conectar, 'Conectar'),
          item(AccionEquipo.archivos, 'Pasar archivos'),
          item(AccionEquipo.nombre, 'Cambiar nombre'),
          item(AccionEquipo.favorito,
              equipo.favorito ? 'Sacar de favoritos' : 'Agregar a favoritos'),
        ]);
    if (accion != null) alAccion(accion);
  }

  @override
  Widget build(BuildContext context) {
    final enLinea = equipo.enLinea ?? false;
    final conNombre = equipo.nombre.isNotEmpty;
    final id = idAgrupado(equipo.id);
    // En los favoritos manda el nombre; en las recientes, el ID.
    final arriba = !reciente && conNombre ? equipo.nombre : id;
    final abajo = reciente ? equipo.nombre : (conNombre ? id : '');
    final tenue = context.palta.texto(12, color: context.palta.secundario);
    return Tocable(
        alTocar: alConectar,
        alClicDerecho: (toque) => _menu(context, toque),
        fondo: context.palta.tarjeta,
        borde: context.palta.linea,
        radio: 10,
        child: Padding(
            padding: EdgeInsets.only(left: 14, right: reciente ? 4 : 14),
            child: Row(children: [
              Icono(Trazo.equipo,
                  color: enLinea
                      ? context.palta.activo
                      : context.palta.bordeCampo),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(arriba,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.palta.texto(14,
                            peso: FontWeight.w500, cifras: Palta.numeros)),
                    if (abajo.isNotEmpty)
                      Text(abajo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.palta.texto(13,
                              color: context.palta.secundario,
                              cifras: Palta.numeros)),
                  ])),
              const SizedBox(width: 8),
              if (equipo.enLinea != null) ...[
                _Presencia(enLinea),
                const SizedBox(width: 6),
                Text(enLinea ? 'En línea' : 'Apagada',
                    style: enLinea ? context.palta.texto(12) : tenue),
              ],
              if (reciente) ...[
                const SizedBox(width: 2),
                Tocable(
                    alTocar: () => alAccion(AccionEquipo.favorito),
                    ayuda: equipo.favorito
                        ? 'Sacar de favoritos'
                        : 'Agregar a favoritos',
                    child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                            child: Icono(
                                equipo.favorito
                                    ? Trazo.favorito
                                    : Trazo.noFavorito,
                                color: equipo.favorito
                                    ? context.palta.activo
                                    : context.palta.bordeCampo)))),
              ],
            ])));
  }
}

/// Punto lleno si la PC está en línea, hueco si no.
class _Presencia extends StatelessWidget {
  final bool enLinea;
  const _Presencia(this.enLinea);

  @override
  Widget build(BuildContext context) => Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: enLinea ? context.palta.activo : null,
          border: enLinea
              ? null
              : Border.all(color: context.palta.bordeCampo, width: 1.5)));
}

/// Agregar una PC a los favoritos o, si se pasa [equipo], cambiarle el nombre.
class CuadroEquipo extends StatefulWidget {
  final Equipo? equipo;
  final Future<String?> Function(Equipo) alGuardar;
  const CuadroEquipo({super.key, this.equipo, required this.alGuardar});

  @override
  State<CuadroEquipo> createState() => _CuadroEquipoState();
}

class _CuadroEquipoState extends State<CuadroEquipo> {
  late final _nombre = TextEditingController(text: widget.equipo?.nombre);
  late final _id =
      TextEditingController(text: idAgrupado(widget.equipo?.id ?? ''));
  late final _editando = widget.equipo != null;
  String? _error;
  bool _esperando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _id.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final id = _id.text.replaceAll(' ', '');
    if (id.isEmpty) {
      setState(() => _error = 'Falta el ID.');
      return;
    }
    setState(() => _esperando = true);
    final error = await widget.alGuardar(Equipo(
        id: id,
        nombre: _nombre.text.trim(),
        favorito: widget.equipo?.favorito ?? true));
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _error = error;
        _esperando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Cuadro(
          titulo: _editando ? 'Cambiar nombre' : 'Agregar PC a favoritos',
          izquierda: Boton('Cancelar', alTocar: () => Navigator.pop(context)),
          derecha: Boton('Guardar',
              principal: true, alTocar: _esperando ? null : _guardar),
          children: [
            Campo(
                etiqueta: 'Nombre',
                ejemplo: 'Por ejemplo, Notebook de Ana',
                control: _nombre,
                foco: true,
                error: _editando ? _error : null,
                alEnviar: _editando && !_esperando ? _guardar : null),
            if (!_editando)
              Campo(
                  etiqueta: 'ID',
                  ejemplo: 'ID de la otra compu',
                  control: _id,
                  error: _error,
                  alEnviar: _esperando ? null : _guardar),
          ]);
}

/// Lo que se eligió en [CuadroClave].
typedef ClaveElegida = ({String clave, bool recordar});

/// Pide la contraseña antes de conectarse. Devuelve `null` si se canceló.
class CuadroClave extends StatefulWidget {
  final String id;
  const CuadroClave(this.id, {super.key});

  @override
  State<CuadroClave> createState() => _CuadroClaveState();
}

class _CuadroClaveState extends State<CuadroClave> {
  final _clave = TextEditingController();
  bool _recordar = false;

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  void _conectar() {
    var clave = _clave.text.trim();
    // La de un solo uso se dicta o se copia con espacios: «482 915».
    if (RegExp(r'^[0-9 ]+$').hasMatch(clave)) clave = clave.replaceAll(' ', '');
    Navigator.pop<ClaveElegida>(
        context, (clave: clave, recordar: _recordar && clave.isNotEmpty));
  }

  @override
  Widget build(BuildContext context) => Cuadro(
          titulo: 'Conectar con ${idAgrupado(widget.id)}',
          izquierda: Boton('Cancelar', alTocar: () => Navigator.pop(context)),
          derecha: Boton('Conectar', principal: true, alTocar: _conectar),
          children: [
            Campo(
                etiqueta: 'Contraseña que te pasó el cliente',
                ejemplo: '6 números',
                control: _clave,
                foco: true,
                alEnviar: _conectar),
            Text('Si la dejás vacía, el cliente ve un pedido para aceptar.',
                style: context.palta.parrafo),
            Fila('Recordar la contraseña',
                detalle: 'Solo sirve con la contraseña fija.',
                derecha: Interruptor(_recordar),
                encendido: _recordar,
                alTocar: () => setState(() => _recordar = !_recordar)),
          ]);
}

/// «Datos de esta PC»: para que otro se conecte a la del técnico.
class CuadroEstaPC extends StatelessWidget {
  final Widget datos;
  const CuadroEstaPC({super.key, required this.datos});

  @override
  Widget build(BuildContext context) => Center(
      child: SingleChildScrollView(
          child: Material(
              color: context.palta.elevado,
              elevation: 12,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                  width: 424,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Datos de esta PC',
                            style: context.palta.tituloChico),
                        const SizedBox(height: 16),
                        datos,
                        const SizedBox(height: 10),
                        Boton('Cerrar', alTocar: () => Navigator.pop(context)),
                      ])))));
}

class PantallaAjustesTecnico extends StatefulWidget {
  final String nombre;

  /// Guarda el nombre que ve el cliente. Devuelve el error, o `null` si pudo.
  final Future<String?> Function(String) alGuardarNombre;

  /// Devuelven qué pasó, o `null` si se canceló. Sin [alExportar], no hay favoritos.
  final Future<String?> Function()? alExportar;
  final Future<String?> Function() alImportar;

  final bool? inicioConWindows;
  final bool claveFija;
  final String version;
  final VoidCallback alVolver;
  final VoidCallback alCambiarInicio;
  final VoidCallback alVerClaveFija;
  final VoidCallback alVerAvanzadas;
  const PantallaAjustesTecnico(
      {super.key,
      required this.nombre,
      required this.alGuardarNombre,
      required this.alExportar,
      required this.alImportar,
      required this.inicioConWindows,
      required this.claveFija,
      required this.version,
      required this.alVolver,
      required this.alCambiarInicio,
      required this.alVerClaveFija,
      required this.alVerAvanzadas});

  @override
  State<PantallaAjustesTecnico> createState() => _PantallaAjustesTecnicoState();
}

class _PantallaAjustesTecnicoState extends State<PantallaAjustesTecnico> {
  late final _nombre = TextEditingController(text: widget.nombre);
  bool _guardado = false;
  String? _error;

  /// Cómo salió la última vez que se exportó o se importó.
  String? _favoritos;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final error = await widget.alGuardarNombre(_nombre.text.trim());
    if (mounted) {
      setState(() {
        _error = error;
        _guardado = error == null;
      });
    }
  }

  Future<void> _conArchivo(Future<String?> Function() hacer) async {
    final resultado = await hacer();
    if (mounted && resultado != null) setState(() => _favoritos = resultado);
  }

  @override
  Widget build(BuildContext context) {
    final vista = _nombre.text.trim();
    return Pagina(
        volverA: 'Volver',
        alVolver: widget.alVolver,
        titulo: 'Ajustes',
        separacion: 0,
        pie: PieVersion(widget.version),
        children: [
          const SizedBox(height: 18),
          Text('Nombre que ve el cliente', style: context.palta.fila),
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Campo(
                    control: _nombre,
                    maximo: 40,
                    error: _error,
                    alCambiar: (_) => setState(() {
                          _guardado = false;
                          _error = null;
                        }),
                    alEnviar: _guardar)),
            const SizedBox(width: 10),
            Boton(_guardado ? 'Guardado' : 'Guardar',
                principal: true, alTocar: vista.isEmpty ? null : _guardar),
          ]),
          const SizedBox(height: 10),
          Container(
              decoration: BoxDecoration(
                  color: context.palta.superficie,
                  borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                LogoEnCuadro(lado: 40, fondo: context.palta.fondo),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Así aparecés en su pantalla',
                          style: context.palta
                              .texto(13, color: context.palta.secundario)),
                      Text(vista.isEmpty ? widget.nombre : vista,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              context.palta.texto(16, peso: FontWeight.w600)),
                    ])),
              ])),
          const SizedBox(height: 10),
          if (widget.inicioConWindows != null)
            FilaInicioWindows(
                encendido: widget.inicioConWindows!,
                alTocar: widget.alCambiarInicio),
          Fila('Favoritos',
              detalle: _favoritos ??
                  'Llevalos a otro equipo con un archivo. No incluye las contraseñas.',
              derecha: Row(mainAxisSize: MainAxisSize.min, children: [
                Enlace('Importar',
                    alTocar: () => _conArchivo(widget.alImportar)),
                if (widget.alExportar != null)
                  Enlace('Exportar',
                      alTocar: () => _conArchivo(widget.alExportar!)),
              ])),
          Fila('Contraseña fija de esta PC',
              detalle: widget.claveFija ? 'Configurada' : 'Sin configurar',
              derecha: const Icono(Trazo.seguir, tamano: 18),
              alTocar: widget.alVerClaveFija),
          FilaAvanzadas(alTocar: widget.alVerAvanzadas),
        ]);
  }
}
