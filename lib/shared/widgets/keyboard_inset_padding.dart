import 'package:flutter/material.dart';

/// Lifts [child] above the on-screen keyboard.
///
/// Only this widget listens to the keyboard inset. Because [child] is passed in
/// already built, each keyboard animation frame just re-lays out the form
/// instead of rebuilding it, which keeps bottom sheets with text fields smooth.
class KeyboardInsetPadding extends StatelessWidget {
  final Widget child;

  const KeyboardInsetPadding({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: child,
    );
  }
}
