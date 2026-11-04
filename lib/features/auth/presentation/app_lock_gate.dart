import 'package:flutter/material.dart';
import '../services/app_lock_manager.dart';
import 'app_lock_screen.dart';

class AppLockGate extends StatelessWidget {
  final Widget child;

  const AppLockGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLockManager().isLockedNotifier,
      builder: (context, isLocked, _) {
        return Stack(
          children: [
            child,
            if (isLocked)
              const Positioned.fill(
                child: AppLockScreen(),
              ),
          ],
        );
      },
    );
  }
}

