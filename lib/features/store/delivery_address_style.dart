import 'package:flutter/material.dart';
import 'store_models.dart';

// Legacy API lists principal as default even when another address is preferred.
String preferredDeliveryAddress(List<Map<String, dynamic>> addresses) {
  for (final address in addresses) {
    final id = stringValue(address['id']);
    if (id.isNotEmpty && id != 'principal' && boolValue(address['is_default'])) {
      return id;
    }
  }
  return 'principal';
}

class DeliveryAddressColors {
  DeliveryAddressColors(ThemeData theme, {required bool eligible})
      : background = eligible
            ? (theme.brightness == Brightness.dark
                ? const Color(0xFF163326) : const Color(0xFFF0FDF4))
            : theme.colorScheme.surfaceContainerHighest,
        foreground = theme.colorScheme.onSurface,
        status = eligible
            ? (theme.brightness == Brightness.dark
                ? const Color(0xFF86EFAC) : const Color(0xFF166534))
            : theme.colorScheme.onSurfaceVariant,
        border = eligible
            ? (theme.brightness == Brightness.dark
                ? const Color(0xFF4C9567) : const Color(0xFF86EFAC))
            : theme.colorScheme.outlineVariant;
  final Color background, foreground, status, border;
}
