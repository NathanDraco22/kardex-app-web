import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

import '../view_controller.dart';

part 'write_invoice_state.dart';

enum CommercialDocumentType {
  invoice,
  order,
  quote,
}

class WriteInvoiceCubit extends Cubit<WriteInvoiceState> {
  WriteInvoiceCubit({
    required this.invoicesRepository,
    required this.ordersRepository,
    this.documentType = CommercialDocumentType.invoice,
    required this.viewController,
  }) : super(WriteInvoiceInitial());

  final InvoicesRepository invoicesRepository;
  final OrdersRepository ordersRepository;

  final CommercialDocumentType documentType;

  final ClientInvoiceViewController viewController;

  bool get isOrder => documentType == CommercialDocumentType.order || documentType == CommercialDocumentType.quote;

  Future<void> createNewInvoice(
    CreateInvoice createInvoice,
    ClientInDb client,
  ) async {
    emit(WriteInvoiceInProgress());
    try {
      final trackingError = SaleTrackingPolicy.validateDocument(
        createInvoice.saleItems,
      );
      if (trackingError != null) {
        emit(WriteInvoiceError(trackingError));
        emit(WriteInvoiceInitial());
        return;
      }

      // El controlador ya aplicó InvoiceTotalsPolicy a las líneas y a la
      // cabecera; no se debe recalcular con la aritmética legada.
      CreateInvoice currentInvoice = createInvoice;
      if (createInvoice.paymentType != PaymentType.credit) {
        final refreshedData = createInvoice.toJson();
        refreshedData['amountPaid'] = createInvoice.total;
        refreshedData['status'] = InvoiceStatus.paid.name;

        currentInvoice = CreateInvoice.fromJson(refreshedData);
      }

      if (isOrder) {
        final status = documentType == CommercialDocumentType.quote ? OrderStatus.draft : OrderStatus.open;
        final createOrder = CreateOrder(
          branchId: createInvoice.branchId,
          clientId: createInvoice.clientId,
          clientInfo: createInvoice.clientInfo,
          description: createInvoice.description,
          saleItems: createInvoice.saleItems,
          paymentType: createInvoice.paymentType,
          discountType: createInvoice.discountType,
          discountValue: createInvoice.discountValue,
          invoiceDiscount: createInvoice.invoiceDiscount,
          totalCost: createInvoice.totalCost,
          total: createInvoice.total,
          status: status,
          amountPaid: createInvoice.amountPaid,
          createdBy: createInvoice.createdBy,
        );

        await ordersRepository.createOrder(createOrder);
        emit(WriteInvoiceSuccess(null));
        emit(WriteInvoiceInitial());
        return;
      }

      final createdInvoice = await invoicesRepository.createInvoice(currentInvoice);
      emit(WriteInvoiceSuccess(createdInvoice));
      emit(WriteInvoiceInitial());
    } catch (error) {
      emit(WriteInvoiceError(error.toString()));
    }
  }

  Future<void> updateInvoice(String invoiceId, UpdateInvoice updateInvoice) async {
    emit(WriteInvoiceInProgress());
    try {
      final updatedInvoice = await invoicesRepository.updateInvoiceById(invoiceId, updateInvoice);
      emit(WriteInvoiceSuccess(updatedInvoice));
      emit(WriteInvoiceInitial());
    } catch (error) {
      emit(WriteInvoiceError(error.toString()));
    }
  }
}
