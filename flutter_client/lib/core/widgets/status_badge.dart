import 'package:flutter/material.dart';
import 'tag_factory.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final tagType = TagFactory.typeFromOrderStatus(status);
    final cfg = TagFactory.config(tagType);
    final displayLabel = tagType == AppTagType.pendingQuote && status.toLowerCase() != 'pending_quote'
        ? status.replaceAll('_', ' ').toUpperCase()
        : cfg.label;

    return AppTag(
      config: cfg,
      labelOverride: displayLabel,
    );
  }
}
