import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Motion duration & curve tokens defined in Section 1.6.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 320);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve standard = Curves.fastOutSlowIn;

  static bool shouldReduceMotion(
    BuildContext context, {
    bool userReduceMotion = false,
  }) {
    return userReduceMotion || MediaQuery.disableAnimationsOf(context);
  }

  static Duration effective(
    BuildContext context,
    Duration duration, {
    bool userReduceMotion = false,
  }) {
    return shouldReduceMotion(context, userReduceMotion: userReduceMotion)
        ? Duration.zero
        : duration;
  }

  /// Fade-through page transition for go_router routes.
  static CustomTransitionPage<T> fadeThroughPage<T>({
    required LocalKey key,
    required Widget child,
    bool reduceMotion = false,
  }) {
    return CustomTransitionPage<T>(
      key: key,
      child: child,
      transitionDuration: reduceMotion ? Duration.zero : base,
      reverseTransitionDuration: reduceMotion ? Duration.zero : fast,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget pageChild,
      ) {
        if (shouldReduceMotion(context, userReduceMotion: reduceMotion)) {
          return pageChild;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: easeOut,
          reverseCurve: standard,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.02),
              end: Offset.zero,
            ).animate(curved),
            child: pageChild,
          ),
        );
      },
    );
  }
}
