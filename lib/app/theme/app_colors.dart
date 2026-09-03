import 'package:flutter/material.dart';

abstract final class AppColors {
  // Marca
  static const Color ambarClaro = Color(0xFFE0A11C);
  static const Color ambarEscuro = Color(0xFFEBB542);

  // Fundos
  static const Color fundoClaro = Color(0xFFEFEDE6);
  static const Color fundoEscuro = Color(0xFF0F110C);
  static const Color superficieClara = Color(0xFFFFFFFF);
  static const Color superficieEscura = Color(0xFF1B1E17);

  // Semânticas — tema claro. Verde e vermelho do protótipo, mais dessaturados
  // que os do Material: ao lado do âmbar da marca, os padrões brigavam.
  static const Color aReceberClaro = Color(0xFF12946A);
  static const Color aPagarClaro = Color(0xFFD8453F);

  // Semânticas — tema escuro
  static const Color aReceberEscuro = Color(0xFF45C78B);
  static const Color aPagarEscuro = Color(0xFFF26B64);
}

@immutable
class SemanticColors extends ThemeExtension<SemanticColors> {
  const SemanticColors({required this.aReceber, required this.aPagar});

  final Color aReceber;
  final Color aPagar;

  static const light = SemanticColors(
    aReceber: AppColors.aReceberClaro,
    aPagar: AppColors.aPagarClaro,
  );

  static const dark = SemanticColors(
    aReceber: AppColors.aReceberEscuro,
    aPagar: AppColors.aPagarEscuro,
  );

  @override
  SemanticColors copyWith({Color? aReceber, Color? aPagar}) {
    return SemanticColors(
      aReceber: aReceber ?? this.aReceber,
      aPagar: aPagar ?? this.aPagar,
    );
  }

  @override
  SemanticColors lerp(ThemeExtension<SemanticColors>? other, double t) {
    if (other is! SemanticColors) return this;
    return SemanticColors(
      aReceber: Color.lerp(aReceber, other.aReceber, t)!,
      aPagar: Color.lerp(aPagar, other.aPagar, t)!,
    );
  }
}
