abstract final class JsonParse {

  static double decimal(Object? valor) => switch (valor) {
    num n => n.toDouble(),
    String s => double.tryParse(s) ?? 0,
    _ => 0,
  };

  static int inteiro(Object? valor) => switch (valor) {
    num n => n.toInt(),
    String s => int.tryParse(s) ?? 0,
    _ => 0,
  };
}
