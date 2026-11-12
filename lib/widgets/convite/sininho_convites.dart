import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:provider/provider.dart";

import "package:allypay_app/app/router.dart";
import "package:allypay_app/providers/convites_provider.dart";

class SininhoConvites extends StatelessWidget {
  const SininhoConvites({super.key});

  @override
  Widget build(BuildContext context) {
    final quantidade = context.watch<ConvitesProvider>().convites.length;

    return IconButton(
      tooltip: "Convites",
      onPressed: () => context.goNamed(AppRoutes.convites),
      icon: Badge.count(
        count: quantidade,
        isLabelVisible: quantidade > 0,
        child: Icon(quantidade > 0 ? Icons.notifications : Icons.notifications_none),
      ),
    );
  }
}
