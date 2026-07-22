/// Configuração de acesso à API da AllyPay (Spring Boot).
abstract final class ApiConfig {
  /// Base URL do backend em desenvolvimento.
  ///
  /// Pegadinha clássica: no **emulador Android** `localhost` é o próprio
  /// emulador, não a máquina — use `10.0.2.2` para alcançar o host.
  /// - Emulador Android: `http://10.0.2.2:8080`
  /// - Dispositivo físico: IP da máquina na rede (ex.: `http://192.168.0.10:8080`)
  /// - iOS simulator / desktop: `http://localhost:8080`
  static const String baseUrl = 'http://10.0.2.2:8080';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
