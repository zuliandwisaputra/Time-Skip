import 'package:flutter/material.dart';

const menuBackground = Color(0xFF0C1425);

class MenuScaffold extends StatelessWidget {
  const MenuScaffold({
    required this.title,
    required this.child,
    this.onBack,
    this.error,
    super.key,
  });
  final String title;
  final Widget child;
  final VoidCallback? onBack;
  final String? error;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: menuBackground,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          maxLines: 1,
          style: const TextStyle(letterSpacing: 2, fontWeight: FontWeight.w800),
        ),
      ),
      leading: onBack == null
          ? null
          : IconButton(
              onPressed: onBack,
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
            ),
    ),
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF182D47), menuBackground, Color(0xFF181B35)],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  error!,
                  style: const TextStyle(color: Color(0xFFFFB5AB)),
                ),
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
