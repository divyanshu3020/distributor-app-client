import 'package:flutter/material.dart';
import 'tag_factory.dart';

class ApproximateBadge extends StatelessWidget {
  final String label;
  final bool compact;

  const ApproximateBadge({
    super.key,
    this.label = 'Approx. Estimate',
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return TagFactory.build(
      AppTagType.approx,
      customLabel: label,
      compact: compact,
    );
  }
}
