import 'package:flutter/material.dart';

import '../../domain/entities/onboarding_item.dart';

class OnboardingSlide extends StatelessWidget {
  final OnboardingItem item;
  final int index;
  final int count;

  const OnboardingSlide({
    super.key,
    required this.item,
    required this.index,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Image.asset(
        item.image,
        fit: BoxFit.cover,
        alignment: Alignment.center,
      ),
    );
  }
}
