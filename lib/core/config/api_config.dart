abstract final class ApiConfig {
  /// No **emulador Android** `localhost` é o próprio emulador, não a máquina:
  /// use `10.0.2.2` para alcançar o host. Dispositivo físico pede o IP da
  /// máquina na rede; iOS simulator e desktop usam `localhost`.
  static const String baseUrl = 'http://10.0.2.2:8080';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
