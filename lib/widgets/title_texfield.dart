import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class TitleTextField extends StatelessWidget {
  const TitleTextField({
    super.key,
    required this.title,
    this.decoration,
    this.keyboardType,
    this.controller,
    this.titleTextAlign,
    this.validator,
    this.initialValue,
    this.tooltip,
    this.focusNode,
    this.autofocus = false,
    this.maxLines = 1,
    this.onEditingComplete,
    this.onChanged,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.style,
    this.readOnly = false,
    this.onTap,
    this.textInputAction,
    this.centerTitle = false,
    this.suffixIcon,
  });

  final InputDecoration? decoration;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final TextEditingController? controller;
  final int maxLines;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? initialValue;
  final String? tooltip;
  final String title;
  final TextAlign? titleTextAlign;
  final TextStyle? style;
  final TextInputAction? textInputAction;
  final bool readOnly;
  final bool centerTitle;
  final Widget? suffixIcon;
  final void Function()? onTap;
  final void Function()? onEditingComplete;

  final String? Function(String? value)? validator;
  final void Function(String value)? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 6,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: centerTitle ? WrapAlignment.center : WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            Text(
              title,
              textAlign: titleTextAlign,
            ),
            if (tooltip != null)
              Tooltip(
                message: tooltip,
                child: Icon(
                  Icons.info,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
          ],
        ),
        TextFormField(
          readOnly: readOnly,
          textInputAction: textInputAction,
          decoration: suffixIcon == null
              ? decoration
              : (decoration ?? const InputDecoration()).copyWith(
                  suffixIcon: decoration?.suffixIcon ?? suffixIcon,
                ),
          onTap: onTap,
          onTapOutside: (event) {},
          onTapUpOutside: (event) {},
          style: style ?? const TextStyle(fontWeight: FontWeight.w500),
          textAlign: titleTextAlign ?? TextAlign.start,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          onChanged: onChanged,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          initialValue: initialValue,
          onEditingComplete: onEditingComplete,
          validator: validator,
        ),
      ],
    );
  }
}
