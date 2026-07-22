import 'package:flutter/material.dart';

/// Tela de transição mostrada enquanto o app decide, no start, se há uma sessão
/// salva para religar (`AuthStatus.unknown`). Some assim que o status resolve.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_balance_wallet_rounded,
              size: 64,
              color: scheme.primary,
            ),
            const SizedBox(height: 16),
            Text('AllyPay', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
