// Colores, letra y piezas comunes de las pantallas propias de Palta PC Remoto.
// Nada de este archivo ni de pantallas_*.dart usa `bind`: reciben los datos hechos,
// así se pueden dibujar y probar sin el resto del programa.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

abstract class Palta {
  static const verde = Color(0xFF7DBA27);
  static const verdeOscuro = Color(0xFF4F7618);
  static const verdeClaro = Color(0xFFDCEBC4);
  static const amarillo = Color(0xFFD6DA17);
  static const tinta = Color(0xFF1A2410);
  static const secundario = Color(0xFF525C47);
  static const superficie = Color(0xFFF4F7EE);
  static const gris = Color(0xFFE6E9E0);
  static const linea = Color(0xFFDFE5D5);
  static const borde = Color(0xFFAAB59A);
  static const bordeCampo = Color(0xFF7B8570);
  static const error = Color(0xFFA3261B);

  static const numeros = [FontFeature.tabularFigures()];

  static TextStyle texto(double tamano,
          {FontWeight peso = FontWeight.w400,
          Color color = tinta,
          double? alto,
          List<FontFeature>? cifras}) =>
      TextStyle(
          fontFamily: 'Lexend',
          fontFamilyFallback: const ['Segoe UI'],
          fontSize: tamano,
          fontWeight: peso,
          color: color,
          height: alto,
          letterSpacing: 0,
          fontFeatures: cifras);

  static final titulo = texto(24, peso: FontWeight.w600, alto: 1.25);
  static final tituloChico = texto(20, peso: FontWeight.w600, alto: 1.25);
  static final parrafo = texto(15, color: secundario, alto: 1.5);
  static final fila = texto(15, peso: FontWeight.w500);
  static final detalle = texto(14, color: secundario, alto: 1.45);
}

/// Dibujos de línea, los mismos trazos de la maqueta.
enum Trazo {
  info('<circle cx="12" cy="12" r="9"/><path d="M12 11v5.5M12 7.6v.1"/>'),
  ayuda(
      '<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.7.3-1 .8-1 1.7M12 16.8v.1"/>'),
  ajustes(
      '<path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/>'),
  copiar(
      '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15H4V4h11v1"/>'),
  renovar('<path d="M20 11a8 8 0 1 0-2 6"/><path d="M20 5v6h-6"/>'),
  volver('<path d="M15 5l-7 7 7 7"/>'),
  seguir('<path d="M9 5l7 7-7 7"/>'),
  reloj('<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>'),
  sinRed(
      '<path d="M3 9a14 14 0 0 1 18 0M6.5 13a9 9 0 0 1 11 0M10 17a3 3 0 0 1 4 0M4 3l16 18"/>'),
  ojo('<path d="M2 12s3.5-6 10-6 10 6 10 6-3.5 6-10 6-10-6-10-6z"/><circle cx="12" cy="12" r="2.5"/>'),
  chat('<path d="M4 5h16v11H9l-5 4z"/>'),
  buscar('<circle cx="11" cy="11" r="6"/><path d="M20 20l-4.5-4.5"/>'),
  mas('<path d="M12 5v14M5 12h14"/>'),
  equipo(
      '<rect x="3" y="4" width="18" height="12" rx="2"/><path d="M8 20h8M12 16v4"/>'),
  nube(
      '<path d="M7 18a4 4 0 0 1 0-8 5.5 5.5 0 0 1 10.5 1.5A3.3 3.3 0 0 1 17 18z"/>');

  final String dibujo;
  const Trazo(this.dibujo);
}

class Icono extends StatelessWidget {
  final Trazo trazo;
  final double tamano;
  final Color color;
  const Icono(this.trazo,
      {super.key, this.tamano = 20, this.color = Palta.tinta});

  @override
  Widget build(BuildContext context) => SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${trazo.dibujo}</svg>',
      width: tamano,
      height: tamano,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn));
}

/// La palta inclinada del logo.
class Logo extends StatelessWidget {
  final double tamano;
  const Logo({super.key, this.tamano = 22});

  static const _palta =
      'M 357.152344 698.933594 C 311.15625 672.378906 295.398438 613.566406 '
      '321.953125 567.570312 C 348.507812 521.574219 407.324219 505.816406 '
      '453.316406 532.371094 C 499.3125 558.925781 515.074219 617.742188 '
      '488.515625 663.734375 C 461.960938 709.730469 403.148438 725.488281 '
      '357.152344 698.933594 M 532.132812 352.078125 L 570.046875 373.96875 L '
      '510.71875 476.734375 L 472.804688 454.84375 Z M 600.238281 643.625 L '
      '642.273438 405.226562 C 649.335938 365.183594 632.65625 324.722656 '
      '600.402344 300.984375 C 642.777344 228.066406 660.550781 207.171875 '
      '716.59375 239.527344 C 739.824219 252.941406 761.519531 256.925781 '
      '781.082031 251.378906 C 816.566406 241.316406 837.003906 203.417969 '
      '855.03125 169.980469 C 858.488281 163.570312 861.753906 157.511719 '
      '865.007812 151.878906 L 844.785156 140.203125 C 841.363281 146.132812 '
      '838.019531 152.332031 834.480469 158.898438 C 818.644531 188.261719 '
      '800.699219 221.546875 774.710938 228.914062 C 761.261719 232.730469 '
      '746.070312 229.585938 728.265625 219.308594 C 650.140625 174.199219 '
      '619.582031 221.238281 580.175781 289.304688 C 543.480469 273.234375 '
      '500.105469 279.019531 468.953125 305.15625 L 283.507812 460.761719 C '
      '234.191406 502.144531 209.121094 562.660156 214.734375 626.789062 C '
      '220.34375 690.929688 255.539062 746.171875 311.296875 778.363281 C '
      '367.046875 810.550781 432.488281 813.410156 490.835938 786.199219 C '
      '549.179688 758.996094 589.054688 707.027344 600.238281 643.625 ';

  @override
  Widget build(BuildContext context) => SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="150 100 750 750"><path fill="#7dba27" d="$_palta"/></svg>',
      width: tamano,
      height: tamano);
}

/// Logo dentro de un cuadrado, al lado del nombre de quien se conecta.
class LogoEnCuadro extends StatelessWidget {
  final double lado;
  final Color fondo;
  const LogoEnCuadro(
      {super.key, this.lado = 48, this.fondo = Palta.superficie});

  @override
  Widget build(BuildContext context) => Container(
      width: lado,
      height: lado,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: fondo, borderRadius: BorderRadius.circular(lado / 5)),
      child: Logo(tamano: lado * 0.7));
}

/// Zona que responde al mouse, al teclado y al lector de pantalla, con el foco siempre a la vista.
class Tocable extends StatelessWidget {
  final VoidCallback? alTocar;
  final Widget child;
  final Color fondo;
  final Color? borde;
  final double radio;
  final String? ayuda;
  final bool? encendido;
  final GestureTapDownCallback? alClicDerecho;
  const Tocable(
      {super.key,
      required this.alTocar,
      required this.child,
      this.fondo = Colors.transparent,
      this.borde,
      this.radio = 8,
      this.ayuda,
      this.encendido,
      this.alClicDerecho});

  @override
  Widget build(BuildContext context) {
    final oscuro = fondo == Palta.tinta;
    Widget w = Material(
        color: fondo,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radio),
            side: borde == null ? BorderSide.none : BorderSide(color: borde!)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: alTocar,
            onSecondaryTapDown: alClicDerecho,
            borderRadius: BorderRadius.circular(radio),
            hoverColor: (oscuro ? Colors.white : Palta.tinta).withOpacity(0.07),
            focusColor: (oscuro ? Colors.white : Palta.tinta).withOpacity(0.18),
            splashColor: (oscuro ? Colors.white : Palta.tinta).withOpacity(0.1),
            highlightColor: Colors.transparent,
            child: child));
    if (ayuda != null) w = Tooltip(message: ayuda!, child: w);
    return Semantics(
        button: encendido == null,
        toggled: encendido,
        label: ayuda,
        enabled: alTocar != null,
        child: w);
  }
}

class Boton extends StatelessWidget {
  final String texto;
  final Trazo? icono;
  final VoidCallback? alTocar;

  /// El principal va lleno; los demás, con borde.
  final bool principal;
  final double alto;
  final double margen;
  const Boton(this.texto,
      {super.key,
      required this.alTocar,
      this.icono,
      this.principal = false,
      this.alto = 48,
      this.margen = 16});

  @override
  Widget build(BuildContext context) {
    final color = principal ? Colors.white : Palta.tinta;
    return Opacity(
        opacity: alTocar == null ? 0.55 : 1,
        child: Tocable(
            alTocar: alTocar,
            fondo: principal ? Palta.tinta : Colors.white,
            borde: principal ? null : Palta.borde,
            radio: 10,
            child: Container(
                height: alto,
                padding: EdgeInsets.symmetric(horizontal: margen),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icono != null) ...[
                        Icono(icono!, color: color),
                        const SizedBox(width: 8)
                      ],
                      Flexible(
                          child: Text(texto,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Palta.texto(15,
                                  peso: FontWeight.w500, color: color))),
                    ]))));
  }
}

/// Texto con ícono que lleva a otra pantalla.
class Enlace extends StatelessWidget {
  final String texto;
  final Trazo? icono;
  final VoidCallback? alTocar;
  final double tamano;
  const Enlace(this.texto,
      {super.key, required this.alTocar, this.icono, this.tamano = 14});

  @override
  Widget build(BuildContext context) => Tocable(
      alTocar: alTocar,
      child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icono != null) ...[
              Icono(icono!),
              if (texto.isNotEmpty) const SizedBox(width: 7)
            ],
            Flexible(
                child: Text(texto,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Palta.texto(tamano))),
          ])));
}

class Interruptor extends StatelessWidget {
  final bool encendido;
  const Interruptor(this.encendido, {super.key});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 44,
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      alignment: encendido ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
          color: encendido ? Palta.verdeOscuro : Colors.white,
          border: Border.all(
              color: encendido ? Palta.verdeOscuro : Palta.bordeCampo),
          borderRadius: BorderRadius.circular(12)),
      child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: encendido ? Colors.white : Palta.bordeCampo)));
}

/// Renglón de los ajustes: título, aclaración y algo a la derecha.
class Fila extends StatelessWidget {
  final String titulo;
  final String? detalle;
  final Widget derecha;
  final VoidCallback? alTocar;
  final bool? encendido;
  const Fila(this.titulo,
      {super.key,
      this.detalle,
      required this.derecha,
      this.alTocar,
      this.encendido});

  @override
  Widget build(BuildContext context) {
    final contenido = Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Palta.linea))),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(titulo, style: Palta.fila),
                if (detalle != null) Text(detalle!, style: Palta.detalle),
              ])),
          const SizedBox(width: 16),
          derecha,
        ]));
    if (alTocar == null) return contenido;
    return Tocable(
        alTocar: alTocar, encendido: encendido, radio: 0, child: contenido);
  }
}

class Campo extends StatelessWidget {
  final String? etiqueta;
  final String? ejemplo;
  final String? aclaracion;
  final String? error;
  final bool oculto;
  final TextEditingController control;
  final double alto;
  final double tamano;
  final bool foco;
  final int? maximo;
  final List<TextInputFormatter>? formato;
  final ValueChanged<String>? alCambiar;
  final VoidCallback? alEnviar;
  const Campo(
      {super.key,
      this.etiqueta,
      required this.control,
      this.ejemplo,
      this.aclaracion,
      this.error,
      this.oculto = false,
      this.alto = 48,
      this.tamano = 16,
      this.foco = false,
      this.maximo,
      this.formato,
      this.alCambiar,
      this.alEnviar});

  OutlineInputBorder _borde(Color color, [double ancho = 1]) =>
      OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: ancho));

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (etiqueta != null) ...[
              Text(etiqueta!, style: Palta.texto(14, peso: FontWeight.w500)),
              const SizedBox(height: 6),
            ],
            SizedBox(
                height: alto,
                child: TextField(
                    controller: control,
                    obscureText: oculto,
                    autofocus: foco,
                    cursorColor: Palta.tinta,
                    style: Palta.texto(tamano),
                    inputFormatters: [
                      if (maximo != null)
                        LengthLimitingTextInputFormatter(maximo),
                      ...?formato
                    ],
                    onChanged: alCambiar,
                    onSubmitted: (_) => alEnviar?.call(),
                    decoration: InputDecoration(
                        hintText: ejemplo,
                        hintStyle: Palta.texto(tamano, color: Palta.secundario),
                        filled: true,
                        fillColor: Colors.white,
                        hoverColor: Colors.transparent,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: (alto - tamano * 1.3) / 2),
                        border: _borde(Palta.bordeCampo),
                        enabledBorder: _borde(
                            error == null ? Palta.bordeCampo : Palta.error),
                        focusedBorder: _borde(
                            error == null ? Palta.tinta : Palta.error, 2)))),
            if (error != null || aclaracion != null) ...[
              const SizedBox(height: 6),
              Text(error ?? aclaracion!,
                  style: Palta.texto(13,
                      color: error == null ? Palta.secundario : Palta.error,
                      alto: 1.4)),
            ],
          ]);
}

/// Página interna: «volver», título y contenido. Si no entra en la ventana, se desplaza.
class Pagina extends StatelessWidget {
  final String volverA;
  final VoidCallback alVolver;
  final String titulo;
  final List<Widget> children;
  final Widget? pie;
  final double separacion;
  const Pagina(
      {super.key,
      this.volverA = 'Volver',
      required this.alVolver,
      required this.titulo,
      required this.children,
      this.separacion = 18,
      this.pie});

  @override
  Widget build(BuildContext context) => ColoredBox(
      color: Colors.white,
      child: LayoutBuilder(
          builder: (context, medida) => SingleChildScrollView(
              child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: medida.maxHeight),
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 12, 28, 20),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Align(
                                      alignment: Alignment.centerLeft,
                                      child: Transform.translate(
                                          offset: const Offset(-8, 0),
                                          child: Enlace(volverA,
                                              icono: Trazo.volver,
                                              alTocar: alVolver))),
                                  const SizedBox(height: 14),
                                  Semantics(
                                      header: true,
                                      child: Text(titulo, style: Palta.titulo)),
                                  for (final c in children) ...[
                                    SizedBox(height: separacion),
                                    c
                                  ],
                                ]),
                            if (pie != null)
                              Padding(
                                  padding: const EdgeInsets.only(top: 18),
                                  child: pie!),
                          ]))))));
}

/// Cuadro de diálogo sobre la ventana.
class Cuadro extends StatelessWidget {
  final String titulo;
  final List<Widget> children;
  final Widget izquierda;
  final Widget derecha;
  const Cuadro(
      {super.key,
      required this.titulo,
      required this.children,
      required this.izquierda,
      required this.derecha});

  @override
  Widget build(BuildContext context) => Center(
      child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Material(
              color: Colors.white,
              elevation: 12,
              shadowColor: Palta.tinta,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                  width: 400,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                            header: true,
                            child: Text(titulo, style: Palta.tituloChico)),
                        for (final c in children) ...[
                          const SizedBox(height: 16),
                          c
                        ],
                        const SizedBox(height: 16),
                        Row(children: [
                          Expanded(child: izquierda),
                          const SizedBox(width: 10),
                          Expanded(child: derecha),
                        ]),
                      ])))));
}

Future<T?> mostrarCuadro<T>(BuildContext context, WidgetBuilder builder) =>
    showDialog<T>(
        context: context,
        barrierColor: Palta.tinta.withOpacity(0.45),
        builder: builder);

/// El ID agrupado de a tres, como lo muestra RustDesk: 101 200 300.
String idAgrupado(String id) {
  final limpio = id.replaceAll(' ', '');
  if (int.tryParse(limpio) == null) return id;
  final primero = limpio.length % 3;
  return [
    if (primero > 0) limpio.substring(0, primero),
    for (var i = primero; i < limpio.length; i += 3) limpio.substring(i, i + 3)
  ].join(' ');
}
