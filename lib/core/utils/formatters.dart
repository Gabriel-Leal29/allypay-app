import "package:intl/intl.dart";

abstract final class Formatters {
  static final NumberFormat _moeda = NumberFormat.currency(locale: "pt_BR", symbol: r"R$");
  static final NumberFormat _valorSimples = NumberFormat("#,##0.00", "pt_BR");

  static final DateFormat _diaMes = DateFormat("dd/MM", "pt_BR");
  static final DateFormat _dataCompleta = DateFormat("dd/MM/yyyy", "pt_BR");
  static final DateFormat _dataApi = DateFormat("yyyy-MM-dd");

  static String dinheiro(num valor) => _moeda.format(valor);

  static String dinheiroDeJson(Object? valor) {
    final numero = switch (valor) {
      num n => n,
      String s => num.tryParse(s) ?? 0,
      _ => 0,
    };
    return dinheiro(numero);
  }

  static String valorParaEdicao(num valor) => _valorSimples.format(valor);

  static double? valorDeTexto(String texto) {
    var limpo = texto.trim().replaceAll(RegExp(r"[^\d,.]"), "");
    if (limpo.isEmpty) {
      return null;
    }
    if (limpo.contains(",")) {
      limpo = limpo.replaceAll(".", "").replaceAll(",", ".");
    }
    return double.tryParse(limpo);
  }

  static String diaMes(DateTime data) => _diaMes.format(data);

  static String dataCompleta(DateTime data) => _dataCompleta.format(data);

  static DateTime dataDaApi(String data) => _dataApi.parseStrict(data);

  static String dataParaApi(DateTime data) => _dataApi.format(data);
}
