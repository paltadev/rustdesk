// Pantallas de la versión para el técnico: conectarse a otras PC y la libreta.
import 'package:flutter/material.dart';

import 'pantallas_cliente.dart';
import 'tema.dart';

/// Una PC de la libreta o de las recientes, lista para mostrar.
class Equipo {
  final String id;
  final String nombre;
  final String etiqueta;

  /// `null` si todavía no se sabe.
  final bool? enLinea;
  final bool enLibreta;
  const Equipo(
      {required this.id,
      this.nombre = '',
      this.etiqueta = '',
      this.enLinea,
      this.enLibreta = false});

  bool coincide(String busqueda) {
    final b = busqueda.toLowerCase().trim();
    return '$nombre $etiqueta'.toLowerCase().contains(b) ||
        (b.replaceAll(' ', '').isNotEmpty &&
            id.contains(b.replaceAll(' ', '')));
  }
}

enum Lista { libreta, recientes }

/// Cómo está la libreta, para decirlo cuando no hay nada que mostrar.
enum EstadoLibreta { lista, cargando, sinSesion, sinConexion }

enum AccionEquipo { conectar, archivos, editar, sacar }

class PantallaTecnico extends StatefulWidget {
  final TextEditingController id;
  final List<Equipo> libreta;
  final List<Equipo> recientes;
  final EstadoLibreta estado;
  final void Function(String id) alConectar;
  final void Function(String id) alPasarArchivos;
  final void Function(Equipo) alGuardar;
  final VoidCallback alGuardarTodas;
  final VoidCallback alAgregar;
  final void Function(Equipo, AccionEquipo) alAccion;
  final VoidCallback alEntrar;
  final VoidCallback alReintentar;
  final VoidCallback alVerDatos;
  final VoidCallback alVerAjustes;
  final Lista listaInicial;
  final Widget? aviso;
  const PantallaTecnico(
      {super.key,
      required this.id,
      required this.libreta,
      required this.recientes,
      required this.estado,
      required this.alConectar,
      required this.alPasarArchivos,
      required this.alGuardar,
      required this.alGuardarTodas,
      required this.alAgregar,
      required this.alAccion,
      required this.alEntrar,
      required this.alReintentar,
      required this.alVerDatos,
      required this.alVerAjustes,
      this.listaInicial = Lista.libreta,
      this.aviso});

  @override
  State<PantallaTecnico> createState() => _PantallaTecnicoState();
}

class _PantallaTecnicoState extends State<PantallaTecnico> {
  late var _lista = widget.listaInicial;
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
            alTocar: () => setState(() => _lista = lista),
            radio: 10,
            fondo: elegida ? Palta.verdeClaro : Colors.transparent,
            child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                child: Text(texto,
                    style: Palta.texto(14,
                        peso: FontWeight.w500,
                        color: elegida ? Palta.tinta : Palta.secundario)))));
  }

  Widget _vacio(String texto, [String? boton, VoidCallback? alTocar]) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child:
                Text(texto, textAlign: TextAlign.center, style: Palta.parrafo)),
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
      return switch (widget.estado) {
        EstadoLibreta.sinSesion => _vacio(
            'Entrá a tu libreta para ver tus PC.', 'Entrar', widget.alEntrar),
        EstadoLibreta.cargando => _vacio('Cargando la libreta.'),
        EstadoLibreta.sinConexion => _vacio(
            'No se pudo abrir la libreta. Fijate que WireGuard esté prendido.',
            'Probar de nuevo',
            widget.alReintentar),
        EstadoLibreta.lista => _vacio('Todavía no hay ninguna PC guardada.',
            'Agregar PC', widget.alAgregar),
      };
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
            alGuardar: () => widget.alGuardar(equipos[i]),
            alAccion: (accion) => widget.alAccion(equipos[i], accion)));
  }

  @override
  Widget build(BuildContext context) {
    final todos = _lista == Lista.libreta ? widget.libreta : widget.recientes;
    final equipos = _buscando
        ? todos.where((e) => e.coincide(_busqueda.text)).toList()
        : todos;
    return ColoredBox(
        color: Colors.white,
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
                            style: Palta.texto(20, peso: FontWeight.w600)),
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
                          _solapa('Libreta', Lista.libreta),
                          const SizedBox(width: 4),
                          _solapa('Recientes', Lista.recientes),
                          const SizedBox(width: 12),
                          Expanded(
                              child: _buscando
                                  ? Campo(
                                      control: _busqueda,
                                      ejemplo: 'Nombre, etiqueta o ID',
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
                                          ? const Icon(Icons.close,
                                              size: 20, color: Palta.tinta)
                                          : const Icono(Trazo.buscar)))),
                          if (_lista == Lista.libreta)
                            Enlace('Agregar PC',
                                icono: Trazo.mas, alTocar: widget.alAgregar)
                          else if (widget.recientes.any((e) => !e.enLibreta))
                            Enlace('Guardar todas en la libreta',
                                alTocar: widget.alGuardarTodas),
                        ]),
                        const SizedBox(height: 16),
                        Expanded(child: _contenido(equipos)),
                      ]))),
          Container(
              color: Palta.superficie,
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 4),
              child: Row(children: [
                if (widget.estado != EstadoLibreta.sinSesion) ...[
                  const Icono(Trazo.nube, tamano: 18, color: Palta.secundario),
                  const SizedBox(width: 8),
                ],
                Expanded(
                    child: switch (widget.estado) {
                  EstadoLibreta.sinSesion => Align(
                      alignment: Alignment.centerLeft,
                      child: Enlace('Entrar a tu libreta',
                          icono: Trazo.nube, alTocar: widget.alEntrar)),
                  EstadoLibreta.sinConexion => Align(
                      alignment: Alignment.centerLeft,
                      child: Enlace('Libreta sin conexión. Probar de nuevo',
                          tamano: 13, alTocar: widget.alReintentar)),
                  _ => Text('Libreta guardada en tu servidor',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Palta.texto(13, color: Palta.secundario)),
                }),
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
  final VoidCallback alGuardar;
  final void Function(AccionEquipo) alAccion;
  const _TarjetaEquipo(this.equipo,
      {required this.reciente,
      required this.alConectar,
      required this.alGuardar,
      required this.alAccion});

  Future<void> _menu(BuildContext context, TapDownDetails toque) async {
    final p = toque.globalPosition;
    PopupMenuItem<AccionEquipo> item(AccionEquipo a, String texto) =>
        PopupMenuItem(
            value: a, height: 40, child: Text(texto, style: Palta.texto(14)));
    final accion = await showMenu<AccionEquipo>(
        context: context,
        color: Colors.white,
        surfaceTintColor: Colors.white,
        position: RelativeRect.fromLTRB(p.dx, p.dy, p.dx, p.dy),
        items: [
          item(AccionEquipo.conectar, 'Conectar'),
          item(AccionEquipo.archivos, 'Pasar archivos'),
          if (equipo.enLibreta) ...[
            item(AccionEquipo.editar, 'Cambiar nombre o etiqueta'),
            item(AccionEquipo.sacar, 'Sacar de la libreta'),
          ],
        ]);
    if (accion != null) alAccion(accion);
  }

  @override
  Widget build(BuildContext context) {
    final enLinea = equipo.enLinea ?? false;
    final conNombre = equipo.nombre.isNotEmpty;
    final id = idAgrupado(equipo.id);
    // En la libreta manda el nombre; en las recientes, el ID.
    final arriba = !reciente && conNombre ? equipo.nombre : id;
    final abajo = reciente ? equipo.nombre : (conNombre ? id : '');
    final tenue = Palta.texto(12, color: Palta.secundario);
    return Tocable(
        alTocar: alConectar,
        alClicDerecho: (toque) => _menu(context, toque),
        fondo: Colors.white,
        borde: Palta.linea,
        radio: 10,
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(children: [
              Icono(Trazo.equipo,
                  color: enLinea && !reciente
                      ? Palta.verdeOscuro
                      : Palta.bordeCampo),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(arriba,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Palta.texto(14,
                            peso: FontWeight.w500, cifras: Palta.numeros)),
                    if (abajo.isNotEmpty)
                      Text(abajo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Palta.texto(13,
                              color: Palta.secundario, cifras: Palta.numeros)),
                  ])),
              const SizedBox(width: 8),
              if (reciente && equipo.enLibreta)
                Text('En la libreta', style: tenue)
              else if (reciente)
                Enlace('Guardar',
                    icono: Trazo.mas, tamano: 13, alTocar: alGuardar)
              else if (equipo.enLinea != null)
                Text(enLinea ? 'En línea' : 'Apagada',
                    style: enLinea ? Palta.texto(12) : tenue),
            ])));
  }
}

/// «Entrar a tu libreta». `alEntrar` devuelve el error, o `null` si entró.
class CuadroEntrar extends StatefulWidget {
  final Future<String?> Function(String usuario, String clave) alEntrar;
  const CuadroEntrar({super.key, required this.alEntrar});

  @override
  State<CuadroEntrar> createState() => _CuadroEntrarState();
}

class _CuadroEntrarState extends State<CuadroEntrar> {
  final _usuario = TextEditingController();
  final _clave = TextEditingController();
  String? _error;
  bool _esperando = false;

  @override
  void dispose() {
    _usuario.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_usuario.text.trim().isEmpty || _clave.text.isEmpty) {
      setState(() => _error = 'Completá el usuario y la contraseña.');
      return;
    }
    setState(() {
      _esperando = true;
      _error = null;
    });
    final error = await widget.alEntrar(_usuario.text.trim(), _clave.text);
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
          titulo: 'Entrar a tu libreta',
          izquierda: Boton('Ahora no', alTocar: () => Navigator.pop(context)),
          derecha: Boton('Entrar',
              principal: true, alTocar: _esperando ? null : _entrar),
          children: [
            Text('Una sola vez en cada equipo tuyo.', style: Palta.parrafo),
            Campo(etiqueta: 'Usuario', control: _usuario, foco: true),
            Campo(
                etiqueta: 'Contraseña',
                control: _clave,
                oculto: true,
                error: _error,
                alEnviar: _esperando ? null : _entrar),
          ]);
}

/// Agregar una PC a la libreta, o cambiarle el nombre y la etiqueta.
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
  late final _etiqueta = TextEditingController(text: widget.equipo?.etiqueta);
  late final _editando = widget.equipo?.enLibreta ?? false;
  String? _error;
  bool _esperando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _id.dispose();
    _etiqueta.dispose();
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
        etiqueta: _etiqueta.text.trim(),
        enLibreta: _editando));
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
          titulo: _editando
              ? 'Cambiar nombre o etiqueta'
              : 'Agregar PC a la libreta',
          izquierda: Boton('Cancelar', alTocar: () => Navigator.pop(context)),
          derecha: Boton('Guardar',
              principal: true, alTocar: _esperando ? null : _guardar),
          children: [
            Campo(
                etiqueta: 'Nombre',
                ejemplo: 'Por ejemplo, Notebook de Ana',
                control: _nombre,
                foco: true),
            if (!_editando)
              Campo(
                  etiqueta: 'ID', ejemplo: 'ID de la otra compu', control: _id),
            Campo(
                etiqueta: 'Etiqueta (opcional)',
                ejemplo: 'Por ejemplo, Comercio',
                control: _etiqueta,
                error: _error,
                alEnviar: _esperando ? null : _guardar),
          ]);
}

/// Confirma antes de sacar una PC de la libreta.
class CuadroSacar extends StatelessWidget {
  final Equipo equipo;
  const CuadroSacar(this.equipo, {super.key});

  @override
  Widget build(BuildContext context) => Cuadro(
          titulo: 'Sacar de la libreta',
          izquierda: Boton('Cancelar', alTocar: () => Navigator.pop(context)),
          derecha: Boton('Sacar',
              principal: true, alTocar: () => Navigator.pop(context, true)),
          children: [
            Text(
                '${equipo.nombre.isEmpty ? idAgrupado(equipo.id) : equipo.nombre} deja de aparecer en la libreta, junto con la contraseña que tenga guardada ahí.',
                style: Palta.parrafo),
          ]);
}

/// Pide la contraseña antes de conectarse. Devuelve lo escrito, o `null` si se canceló.
class CuadroClave extends StatefulWidget {
  final String id;
  const CuadroClave(this.id, {super.key});

  @override
  State<CuadroClave> createState() => _CuadroClaveState();
}

class _CuadroClaveState extends State<CuadroClave> {
  final _clave = TextEditingController();

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  void _conectar() {
    var clave = _clave.text.trim();
    // La de un solo uso se dicta o se copia con espacios: «482 915».
    if (RegExp(r'^[0-9 ]+$').hasMatch(clave)) clave = clave.replaceAll(' ', '');
    Navigator.pop(context, clave);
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
                style: Palta.parrafo),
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
              color: Colors.white,
              elevation: 12,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                  width: 424,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Datos de esta PC', style: Palta.tituloChico),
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

  /// `null` si no entró a la libreta.
  final String? cuenta;
  final bool? inicioConWindows;
  final bool claveFija;
  final String version;
  final VoidCallback alVolver;
  final VoidCallback alCuenta;
  final VoidCallback alCambiarInicio;
  final VoidCallback alVerClaveFija;
  final VoidCallback alVerAvanzadas;
  const PantallaAjustesTecnico(
      {super.key,
      required this.nombre,
      required this.alGuardarNombre,
      required this.cuenta,
      required this.inicioConWindows,
      required this.claveFija,
      required this.version,
      required this.alVolver,
      required this.alCuenta,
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

  @override
  Widget build(BuildContext context) {
    final vista = _nombre.text.trim();
    return Pagina(
        volverA: 'Libreta',
        alVolver: widget.alVolver,
        titulo: 'Ajustes',
        separacion: 0,
        pie: PieVersion(widget.version),
        children: [
          const SizedBox(height: 18),
          Text('Nombre que ve el cliente', style: Palta.fila),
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
                  color: Palta.superficie,
                  borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                const LogoEnCuadro(lado: 40, fondo: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Así aparecés en su pantalla',
                          style: Palta.texto(13, color: Palta.secundario)),
                      Text(vista.isEmpty ? widget.nombre : vista,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Palta.texto(16, peso: FontWeight.w600)),
                    ])),
              ])),
          const SizedBox(height: 10),
          Fila('Cuenta de la libreta',
              detalle: widget.cuenta ?? 'Sin entrar',
              derecha: Enlace(
                  widget.cuenta == null ? 'Entrar' : 'Cerrar sesión',
                  alTocar: widget.alCuenta)),
          if (widget.inicioConWindows != null)
            FilaInicioWindows(
                encendido: widget.inicioConWindows!,
                alTocar: widget.alCambiarInicio),
          Fila('Contraseña fija de esta PC',
              detalle: widget.claveFija ? 'Configurada' : 'Sin configurar',
              derecha: const Icono(Trazo.seguir, tamano: 18),
              alTocar: widget.alVerClaveFija),
          FilaAvanzadas(alTocar: widget.alVerAvanzadas),
        ]);
  }
}
