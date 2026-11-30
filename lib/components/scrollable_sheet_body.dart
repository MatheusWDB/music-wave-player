import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Corpo de folha modal com conteúdo de altura fixa.
///
/// Rola quando falta altura (tela na horizontal, teclado aberto) e respeita
/// as áreas seguras: laterais (entalhe da câmera) e embaixo (barra de
/// navegação ou teclado). Use dentro do `Material` da folha, no lugar do
/// `Padding` + `Column`.
class ScrollableSheetBody extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const ScrollableSheetBody({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(24, 20, 24, 24),
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // O teclado cobre a barra de navegação: vale o maior dos dois, não a soma.
    final bottomSafe = math.max(media.padding.bottom, media.viewInsets.bottom);

    return SafeArea(
      top: false,
      bottom: false,
      child: SingleChildScrollView(
        padding: padding.copyWith(bottom: padding.bottom + bottomSafe),
        child: child,
      ),
    );
  }
}
