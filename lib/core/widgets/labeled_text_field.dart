import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';

/// A text field with its label above (13/600) and a helper or error line
/// below (12), as in the form mockups (Onboard, Create, Join).
class LabeledTextField extends StatelessWidget {
  const LabeledTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    this.enabled = true,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;

  /// Replaces the helper line when non-null.
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The field carries the label for screen readers; the visible one is
        // decoration.
        ExcludeSemantics(child: Text(label, style: text.labelMedium)),
        const SizedBox(height: 6),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textCapitalization: textCapitalization,
            autofillHints: autofillHints,
            inputFormatters: inputFormatters,
            style: text.bodyLarge,
            decoration: InputDecoration(
              hintText: hint,
              // An empty error widget gives the red border; the message is
              // drawn below, flush with the label as in the designs
              // (Material would indent it to the text inside the field).
              error: error == null ? null : const SizedBox.shrink(),
            ),
          ),
        ),
        if (error != null || helper != null) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: error != null,
            child: Text(
              error ?? helper!,
              style: error != null
                  ? text.bodySmall!.copyWith(color: context.colors.danger)
                  : text.bodySmall,
            ),
          ),
        ],
      ],
    );
  }
}
