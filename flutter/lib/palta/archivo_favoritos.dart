// El archivo para llevar los favoritos a otro equipo: solo ID y nombre, sin contraseñas.
import 'dart:convert';

import 'pantallas_tecnico.dart';

const _tipo = 'favoritos-palta-pc-remoto';

String nombreDelArchivo(DateTime dia) =>
    'Favoritos Palta PC Remoto ${dia.toIso8601String().substring(0, 10)}.json';

String escribirFavoritos(List<Equipo> favoritos) =>
    const JsonEncoder.withIndent('  ').convert({
      'tipo': _tipo,
      'favoritos': [
        for (final e in favoritos) {'id': e.id, 'nombre': e.nombre}
      ]
    });

/// Lo que se puede usar del archivo, sin repetidos. `null` si no es uno de los nuestros.
List<Equipo>? leerFavoritos(String texto) {
  final Object? datos;
  try {
    datos = jsonDecode(texto.replaceFirst('\uFEFF', ''));
  } on FormatException {
    return null;
  }
  if (datos is! Map || datos['tipo'] != _tipo) return null;
  final lista = datos['favoritos'];
  if (lista is! List) return null;
  final leidos = <String, Equipo>{};
  for (final pc in lista) {
    if (pc is! Map) continue;
    final id = pc['id'], nombre = pc['nombre'];
    // El ID termina siendo el nombre de un archivo: nada de barras ni de signos raros.
    if (id is! String || !RegExp(r'^[\w.:@-]{1,100}$').hasMatch(id)) continue;
    leidos.putIfAbsent(
        id,
        () => Equipo(
            id: id,
            nombre: nombre is String ? nombre.trim() : '',
            favorito: true));
  }
  return leidos.values.toList();
}
