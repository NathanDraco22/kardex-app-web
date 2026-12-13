import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Celda reutilizable para ingresar la cantidad de una variante.
///
/// Muestra el campo numérico, el stock disponible y resalta visualmente
/// cuando la cantidad ingresada es mayor que cero.
class VariantCellInput extends StatefulWidget {
  const VariantCellInput({
    super.key,
    required this.quantity,
    required this.availableStock,
    required this.enabled,
    required this.onChanged,
    this.maxQuantity,
    this.focusNode,
    this.onNavigate,
    this.showStockLabel = true,
    this.priceLabel,
  });

  final int quantity;
  final int availableStock;
  final bool enabled;
  final int? maxQuantity;
  final ValueChanged<int> onChanged;
  final FocusNode? focusNode;
  final void Function(LogicalKeyboardKey key)? onNavigate;
  final bool showStockLabel;
  final String? priceLabel;

  @override
  State<VariantCellInput> createState() => _VariantCellInputState();
}

class _VariantCellInputState extends State<VariantCellInput> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.quantity > 0 ? widget.quantity.toString() : '',
    );
    widget.focusNode?.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant VariantCellInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChange);
      widget.focusNode?.addListener(_handleFocusChange);
    }
    final expectedText = widget.quantity > 0 ? widget.quantity.toString() : '';
    if (_controller.text != expectedText) {
      _controller.value = TextEditingValue(
        text: expectedText,
        selection: TextSelection.collapsed(offset: expectedText.length),
      );
    }
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_handleFocusChange);
    _controller.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() {});
  }

  void _handleTextChanged(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      widget.onChanged(0);
      return;
    }
    var parsed = int.tryParse(trimmed) ?? 0;
    if (parsed < 0) parsed = 0;
    if (widget.maxQuantity != null && parsed > widget.maxQuantity!) {
      parsed = widget.maxQuantity!;
      final clampedText = parsed > 0 ? parsed.toString() : '';
      _controller.value = TextEditingValue(
        text: clampedText,
        selection: TextSelection.collapsed(offset: clampedText.length),
      );
    }
    widget.onChanged(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasSelection = widget.quantity > 0;
    final hasFocus = widget.focusNode?.hasFocus == true;
    final outOfStock = !widget.enabled;

    final borderColor = (hasFocus || hasSelection)
        ? Colors.amber.shade700
        : outOfStock
            ? colorScheme.outlineVariant.withValues(alpha: 0.4)
            : colorScheme.outlineVariant;

    final backgroundColor = outOfStock
        ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.35)
        : (hasFocus || hasSelection)
            ? Colors.amber.shade200.withValues(alpha: hasFocus ? 0.55 : 0.4)
            : colorScheme.surface;

    return Focus(
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent || widget.onNavigate == null) {
          return KeyEventResult.ignored;
        }
        final key = event.logicalKey;
        if (key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowDown ||
            key == LogicalKeyboardKey.enter) {
          widget.onNavigate!(key);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowLeft) {
          final sel = _controller.selection;
          if (sel.isCollapsed && sel.baseOffset <= 0) {
            widget.onNavigate!(key);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        }
        if (key == LogicalKeyboardKey.arrowRight) {
          final sel = _controller.selection;
          if (sel.isCollapsed && sel.extentOffset >= _controller.text.length) {
            widget.onNavigate!(key);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        }
        return KeyEventResult.ignored;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: borderColor,
            width: hasSelection ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 44,
              child: TextField(
                controller: _controller,
                focusNode: widget.focusNode,
                enabled: widget.enabled,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: hasSelection ? FontWeight.w700 : FontWeight.w500,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: widget.enabled ? '0' : '—',
                  hintStyle: TextStyle(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: InputBorder.none,
                ),
                onChanged: _handleTextChanged,
              ),
            ),
            if (widget.priceLabel != null && widget.priceLabel!.isNotEmpty)
              Text(
                widget.priceLabel!,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (widget.showStockLabel)
              Text(
                outOfStock
                    ? 'Sin stock'
                    : 'Disp: ${widget.availableStock}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: outOfStock
                      ? colorScheme.error.withValues(alpha: 0.8)
                      : colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}
