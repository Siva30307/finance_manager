import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A consistently styled [TextFormField] wrapper that applies
/// the app theme's InputDecoration and provides convenient
/// properties for common text field configurations.
class CustomTextField extends StatelessWidget {
  /// The label text displayed above the field.sa
  final String? label;

  /// Hint text displayed inside the field when empty.
  final String? hint;

  /// The text editing controller.
  final TextEditingController? controller;

  /// Form field validator function.
  final String? Function(String?)? validator;

  /// The keyboard type for this text field.
  final TextInputType? keyboardType;

  /// An icon displayed at the start of the field.
  final IconData? prefixIcon;

  /// A widget displayed at the end of the field.
  final Widget? suffixIcon;

  /// The maximum number of lines for the text field.
  final int maxLines;

  /// Whether the text field is read-only.
  final bool readOnly;

  /// Callback when the text field is tapped.
  final VoidCallback? onTap;

  /// Whether to obscure text (for passwords).
  final bool obscureText;

  /// Callback when the text changes.
  final ValueChanged<String>? onChanged;

  /// Input formatters to restrict input.
  final List<TextInputFormatter>? inputFormatters;

  /// Initial value for the field.
  final String? initialValue;

  /// Whether the field is enabled.
  final bool enabled;

  /// The text input action (e.g., next, done).
  final TextInputAction? textInputAction;

  const CustomTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
    this.obscureText = false,
    this.onChanged,
    this.inputFormatters,
    this.initialValue,
    this.enabled = true,
    this.textInputAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: obscureText ? 1 : maxLines,
      readOnly: readOnly,
      onTap: onTap,
      obscureText: obscureText,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
      initialValue: initialValue,
      enabled: enabled,
      textInputAction: textInputAction,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 22)
            : null,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.primary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.error,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.error,
            width: 1.5,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
      ),
    );
  }
}
