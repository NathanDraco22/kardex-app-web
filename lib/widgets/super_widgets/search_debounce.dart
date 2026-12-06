import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/barcode_scanner/barcode_scanner_icon_button.dart';

class SearchFieldDebounced extends StatefulWidget {
  const SearchFieldDebounced({
    super.key,
    this.controller,
    this.onSearch,
    this.autoFocus = false,
    this.duration = const Duration(milliseconds: 500),
    this.hasPrefixIcon = true,
    this.enableBarcodeScanner = false,
    this.suffixIcon,
    this.textInputAction,
    this.onEditingComplete,
    this.onSubmitted,
    this.hintText,
    this.focusNode,
  });

  final Duration duration;
  final TextEditingController? controller;
  final void Function(String)? onSearch;
  final bool autoFocus;
  final bool hasPrefixIcon;
  final bool enableBarcodeScanner;
  final Widget? suffixIcon;
  final TextInputAction? textInputAction;
  final void Function()? onEditingComplete;
  final void Function(String)? onSubmitted;
  final String? hintText;
  final FocusNode? focusNode;

  @override
  State<SearchFieldDebounced> createState() => _SearchFieldDebouncedState();
}

class _SearchFieldDebouncedState extends State<SearchFieldDebounced> {
  Timer? _debounceTime;
  TextEditingController? _internalController;

  TextEditingController get _effectiveController =>
      widget.controller ?? (_internalController ??= TextEditingController());

  @override
  void dispose() {
    _debounceTime?.cancel();
    _internalController?.dispose();
    super.dispose();
  }

  Widget? _buildSuffixIcon() {
    if (widget.suffixIcon != null) return widget.suffixIcon;
    if (!widget.enableBarcodeScanner || !isBarcodeScannerSupported()) {
      return null;
    }
    return BarcodeScannerIconButton(
      onScanned: (code) {
        _debounceTime?.cancel();
        _effectiveController.text = code;
        widget.onSearch?.call(code);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      focusNode: widget.focusNode,
      controller: _effectiveController,
      autofocus: widget.autoFocus,
      style: const TextStyle(fontWeight: FontWeight.w500),
      textInputAction: widget.textInputAction,
      onEditingComplete: widget.onEditingComplete ?? () {},
      onSubmitted: widget.onSubmitted,
      onChanged: (value) {
        _debounceTime?.cancel();
        _debounceTime = Timer(widget.duration, () {
          widget.onSearch?.call(value);
        });
      },
      decoration: InputDecoration(
        isCollapsed: false,
        border: const OutlineInputBorder(),
        prefixIcon: widget.hasPrefixIcon ? const Icon(Icons.search, size: 16) : null,
        suffixIcon: _buildSuffixIcon(),
        label: const Text("Buscar..."),
        hintText: widget.hintText,
      ),
    );
  }
}
