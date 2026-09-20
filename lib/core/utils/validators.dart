import "package:allypay_app/core/utils/formatters.dart";

abstract final class Validators {
  static final RegExp _email = RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$");
  static final RegExp _codigo = RegExp(r"^\d{6}$");

  static String? obrigatorio(String? valor, [String mensagem = "Preencha este campo."]) {
    return (valor?.trim().isEmpty ?? true) ? mensagem : null;
  }

  /// Espelha o `@Positive` do back — barra aqui o que ele recusaria com 400.
  static String? valorMonetario(String? texto) {
    final valor = Formatters.valorDeTexto(texto ?? "");
    if (valor == null) {
      return "Informe o valor.";
    }
    if (valor <= 0) {
      return "O valor deve ser maior que zero.";
    }
    return null;
  }

  static String? email(String? valor) {
    final email = valor?.trim() ?? "";
    if (email.isEmpty) {
      return "Informe seu e-mail.";
    }
    if (!_email.hasMatch(email)) {
      return "E-mail inválido.";
    }
    return null;
  }

  static String? nome(String? valor) {
    final nome = valor?.trim() ?? "";
    if (nome.isEmpty) {
      return "O nome é obrigatório.";
    }
    if (nome.length < 2 || nome.length > 100) {
      return "O nome deve ter entre 2 e 100 caracteres.";
    }
    return null;
  }

  static String? senha(String? valor) {
    if (valor == null || valor.isEmpty) {
      return "Informe sua senha.";
    }
    return null;
  }

  /// Mesma mensagem do `@NotBlank` do back na troca de senha.
  static String? senhaAtual(String? valor) {
    if (valor == null || valor.isEmpty) {
      return "A senha atual é obrigatória.";
    }
    return null;
  }

  static String? senhaNova(String? valor) {
    if (valor == null || valor.isEmpty) {
      return "Crie uma senha.";
    }
    if (valor.length < 6) {
      return "A senha precisa ter ao menos 6 caracteres.";
    }
    return null;
  }

  static String? codigo(String? valor) {
    final codigo = valor?.trim() ?? "";
    if (codigo.isEmpty) {
      return "Informe o código que enviamos por e-mail.";
    }
    if (!_codigo.hasMatch(codigo)) {
      return "O código tem 6 dígitos.";
    }
    return null;
  }
}
