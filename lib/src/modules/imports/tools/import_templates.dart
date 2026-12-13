import 'dart:convert';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:kardex_business/kardex_business.dart';

class ImportTemplate {
  const ImportTemplate({
    required this.fileName,
    required this.content,
    required this.columns,
  });

  final String fileName;
  final String content;
  final List<String> columns;
}

class ImportTemplates {
  ImportTemplates._();

  static const _productColumns = [
    "name",
    "description",
    "code",
    "brandName",
    "unitName",
    "unitScale",
    "categoryName",
    "tags",
    "hasIva",
    "isActive",
    "quantity",
    "cost",
    "price",
    "price2",
    "price3",
    "price4",
  ];

  static const _branchInventoryColumns = [
    "code",
    "name",
    "brandName",
    "unitScale",
    "quantity",
    "cost",
    "price",
    "price2",
    "price3",
    "price4",
  ];

  static const _clientColumns = [
    "name",
    "cardId",
    "phone",
    "address",
    "location",
    "email",
    "group",
    "creditLimit",
    "initialBalance",
  ];

  static const _supplierColumns = [
    "name",
    "cardId",
    "email",
    "phone",
  ];

  static const _accountsPayableColumns = [
    "supplierName",
    "docNumber",
    "date",
    "expirationDate",
    "amount",
    "amountPaid",
    "description",
  ];

  static ImportTemplate forType(ImportType type) {
    return switch (type) {
      ImportType.initialInventory => _productTemplate(
        fileName: "plantilla_inventario_inicial.csv",
      ),
      ImportType.inventory => _productTemplate(
        fileName: "plantilla_inventario.csv",
      ),
      ImportType.branchInventory => ImportTemplate(
        fileName: "plantilla_inventario_sucursal.csv",
        content: "${_branchInventoryColumns.join(",")}\n",
        columns: _branchInventoryColumns,
      ),
      ImportType.clients => ImportTemplate(
        fileName: "plantilla_clientes.csv",
        content: "${_clientColumns.join(",")}\n",
        columns: _clientColumns,
      ),
      ImportType.suppliers => ImportTemplate(
        fileName: "plantilla_proveedores.csv",
        content: "${_supplierColumns.join(",")}\n",
        columns: _supplierColumns,
      ),
      ImportType.accountsPayable => ImportTemplate(
        fileName: "plantilla_cuentas_por_pagar.csv",
        content: "${_accountsPayableColumns.join(",")}\n",
        columns: _accountsPayableColumns,
      ),
      ImportType.jsonInventory => ImportTemplate(
        fileName: "plantilla_inventario_completo.json",
        content: jsonInventoryTemplate(),
        columns: const [
          "schemaVersion",
          "products[].name",
          "code",
          "isVariantParent",
          "variantAxes",
          "variants",
          "image",
          "extraUnits",
          "stock",
          "cost",
          "prices",
        ],
      ),
    };
  }

  static String jsonInventoryTemplate() {
    final payload = {
      "schemaVersion": 1,
      "exportedAt": 1735689600000,
      "branchId": "",
      "products": [
        {
          "name": "Gorra Clásica",
          "name2": "Gorra deportiva de algodón",
          "code": "GOR-001",
          "altCode": "",
          "brandName": "KardexWear",
          "categoryName": "Accesorios",
          "unitName": "Unidad",
          "productType": "item",
          "image": "https://ejemplo.com/gorra.jpg",
          "tags": ["accesorios", "gorra"],
          "hasIva": true,
          "isActive": true,
          "isVariantParent": false,
          "extraUnits": <Map<String, dynamic>>[],
          "stock": 25,
          "cost": 1500,
          "prices": {
            "salePrice": 2500,
            "salePrice2": 2300,
            "salePrice3": 0,
            "salePrice4": 0,
            "salePrice5": 0,
            "salePrice6": 0,
          },
        },
        {
          "name": "Camiseta Básica",
          "name2": "Camiseta de algodón con variantes",
          "code": "CAM-001",
          "altCode": "",
          "brandName": "KardexWear",
          "categoryName": "Ropa",
          "unitName": "Unidad",
          "productType": "item",
          "image": "https://ejemplo.com/camiseta.jpg",
          "tags": ["ropa", "camiseta"],
          "hasIva": true,
          "isActive": true,
          "isVariantParent": true,
          "variantAxes": ["Talla", "Color"],
          "extraUnits": <Map<String, dynamic>>[],
          "variants": [
            {
              "code": "CAM-001-S-NEG",
              "altCode": "",
              "variantAttributes": {"Talla": "S", "Color": "Negro"},
              "image": "",
              "isActive": true,
              "stock": 10,
              "cost": 2000,
              "prices": {
                "salePrice": 3500,
                "salePrice2": 3200,
                "salePrice3": 0,
                "salePrice4": 0,
                "salePrice5": 0,
                "salePrice6": 0,
              },
            },
            {
              "code": "CAM-001-M-BLA",
              "altCode": "",
              "variantAttributes": {"Talla": "M", "Color": "Blanco"},
              "image": "https://ejemplo.com/camiseta-blanca.jpg",
              "isActive": true,
              "stock": 15,
              "cost": 2000,
              "prices": {
                "salePrice": 3500,
                "salePrice2": 3200,
                "salePrice3": 0,
                "salePrice4": 0,
                "salePrice5": 0,
                "salePrice6": 0,
              },
            },
          ],
        },
      ],
    };

    return const JsonEncoder.withIndent("  ").convert(payload);
  }

  static Future<String?> saveJsonContent({
    required String fileName,
    required String content,
    String dialogTitle = "Guardar archivo JSON",
  }) {
    final bytes = Uint8List.fromList(utf8.encode(content));
    return saveJsonBytes(
      fileName: fileName,
      bytes: bytes,
      dialogTitle: dialogTitle,
    );
  }

  static Future<String?> saveJsonBytes({
    required String fileName,
    required Uint8List bytes,
    String dialogTitle = "Guardar archivo JSON",
  }) async {
    final baseName = fileName.toLowerCase().endsWith(".json")
        ? fileName.substring(0, fileName.length - 5)
        : fileName;

    if (kIsWeb) {
      return FileSaver.instance.saveFile(
        name: baseName,
        bytes: bytes,
        fileExtension: "json",
        mimeType: MimeType.json,
      );
    }

    try {
      return await FileSaver.instance.saveAs(
        name: baseName,
        bytes: bytes,
        fileExtension: "json",
        mimeType: MimeType.json,
        dialogTitle: dialogTitle,
      );
    } catch (error) {
      debugPrint(
        "No se pudo abrir el diálogo Guardar como: $error. "
        "Guardando el archivo JSON directamente en Descargas.",
      );
      return FileSaver.instance.saveFile(
        name: baseName,
        bytes: bytes,
        fileExtension: "json",
        mimeType: MimeType.json,
      );
    }
  }

  static ImportTemplate _productTemplate({required String fileName}) {
    return ImportTemplate(
      fileName: fileName,
      content: "${_productColumns.join(",")}\n",
      columns: _productColumns,
    );
  }
}
