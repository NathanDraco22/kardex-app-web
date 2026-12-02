part of '../purchase_entry_detail_web_screen.dart';

class _DetailContentSection extends StatelessWidget {
  const _DetailContentSection({required this.entry});

  final PurchaseEntryInDb entry;

  @override
  Widget build(BuildContext context) {
    return PurchaseEntryItemTable(entry: entry);
  }
}
