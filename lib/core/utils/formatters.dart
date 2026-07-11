import 'package:intl/intl.dart';

/// Formatação pt-BR de dinheiro e datas usada em todo o app.
///
/// A API envia valores monetários como número decimal (BigDecimal no back);
/// aqui eles chegam como `num` ou `String` do JSON.
abstract final class Formatters {
  static final NumberFormat _moeda = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );

  static final DateFormat _diaMes = DateFormat('dd/MM', 'pt_BR');
  static final DateFormat _dataCompleta = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final DateFormat _dataApi = DateFormat('yyyy-MM-dd');

  /// `1234.56` → `R$ 1.234,56`.
  static String dinheiro(num valor) => _moeda.format(valor);

  /// Valor vindo do JSON (`num` ou `String`) → `R$ 1.234,56`.
  static String dinheiroDeJson(Object? valor) {
    final numero = switch (valor) {
      num n => n,
      String s => num.tryParse(s) ?? 0,
      _ => 0,
    };
    return dinheiro(numero);
  }

  /// `DateTime` → `dd/MM` (padrão das listas do protótipo).
  static String diaMes(DateTime data) => _diaMes.format(data);

  /// `DateTime` → `dd/MM/yyyy`.
  static String dataCompleta(DateTime data) => _dataCompleta.format(data);

  /// `"YYYY-MM-DD"` (formato da API) → `DateTime`.
  static DateTime dataDaApi(String data) => _dataApi.parseStrict(data);

  /// `DateTime` → `"YYYY-MM-DD"` para enviar à API.
  static String dataParaApi(DateTime data) => _dataApi.format(data);
}
