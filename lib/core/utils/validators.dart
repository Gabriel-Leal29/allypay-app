abstract final class Validators {
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? obrigatorio(
    String? valor, [
    String mensagem = 'Preencha este campo.',
  ]) {
    return (valor?.trim().isEmpty ?? true) ? mensagem : null;
  }

  static String? email(String? valor) {
    final email = valor?.trim() ?? '';
    if (email.isEmpty) return 'Informe seu e-mail.';
    if (!_email.hasMatch(email)) return 'E-mail inválido.';
    return null;
  }

  static String? senha(String? valor) {
    if (valor == null || valor.isEmpty) return 'Informe sua senha.';
    return null;
  }

  static String? senhaNova(String? valor) {
    if (valor == null || valor.isEmpty) return 'Crie uma senha.';
    if (valor.length < 6) return 'A senha precisa ter ao menos 6 caracteres.';
    return null;
  }
}
