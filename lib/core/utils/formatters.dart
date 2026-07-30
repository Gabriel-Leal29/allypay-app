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

  /// Sem símbolo — para preencher campo de formulário: `1234.5` → `1.234,50`.
  static final NumberFormat _valorSimples = NumberFormat('#,##0.00', 'pt_BR');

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

  /// Valor para dentro de um campo editável (sem `R$`).
  static String valorParaEdicao(num valor) => _valorSimples.format(valor);

  /// O que o usuário digitou → número. `null` quando não dá para ler.
  ///
  /// Havendo vírgula, ela é o separador decimal e o ponto é de milhar — é como
  /// se escreve em pt-BR. Sem vírgula, o ponto é tratado como decimal
  /// (`120.50`), então `1.234` sem centavos vira `1,234`; digitar milhar sem
  /// centavos é raro o bastante para não valer uma máscara de entrada.
  static double? valorDeTexto(String texto) {
    var limpo = texto.trim().replaceAll(RegExp(r'[^\d,.]'), '');
    if (limpo.isEmpty) return null;
    if (limpo.contains(',')) {
      limpo = limpo.replaceAll('.', '').replaceAll(',', '.');
    }
    return double.tryParse(limpo);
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
