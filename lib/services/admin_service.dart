import 'dart:io';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'dart:typed_data';
import 'dart:convert';
import 'api_service.dart';
import 'excel_helper.dart';

/// Service to handle Admin operations like Excel Import/Export and Syncing.
class AdminService {

  // ==================== TEMPLATE DOWNLOADS ====================

  /// Downloads the Store Masterfile template
  Future<String?> downloadStoreTemplate() async {
    final bytes = ExcelHelper.generateStoreTemplate();
    if (bytes == null) return null;
    return _saveFile(Uint8List.fromList(bytes), 'store_masterfile_template.xlsx');
  }

  /// Downloads the Item Masterfile template
  Future<String?> downloadItemTemplate() async {
    final bytes = ExcelHelper.generateItemTemplate();
    if (bytes == null) return null;
    return _saveFile(Uint8List.fromList(bytes), 'item_masterfile_template.xlsx');
  }

  // ==================== SERVER DATA DOWNLOADS ====================

  /// Downloads current stores from server as Excel
  Future<String?> downloadStoresFromServer() async {
    final stores = await ApiService.getStoresForExport();
    if (stores == null || stores.isEmpty) return null;

    var excel = Excel.createExcel();
    String sheetName = "Store Masterfile";
    excel.rename("Sheet1", sheetName);
    Sheet sheet = excel[sheetName];

    // Add Headers — matching database schema exactly
    sheet.appendRow([
      TextCellValue('store code'),
      TextCellValue('store name'),
      TextCellValue('location'),
      TextCellValue('rack count'),
      TextCellValue('active'),
    ]);

    // Add data rows
    for (var store in stores) {
      sheet.appendRow([
        TextCellValue(store['storeCode']?.toString() ?? ''),
        TextCellValue(store['storeName']?.toString() ?? ''),
        TextCellValue(store['location']?.toString() ?? ''),
        TextCellValue(store['rackCount']?.toString() ?? ''),
        TextCellValue(store['isActive']?.toString() ?? 'true'),
      ]);
    }

    var encodedBytes = excel.encode();
    if (encodedBytes == null) return null;
    return _saveFile(Uint8List.fromList(encodedBytes), 'store_masterfile_data.xlsx');
  }

  /// Downloads current items from server as Excel
  Future<String?> downloadItemsFromServer() async {
    final items = await ApiService.getItemsForExport();
    if (items == null || items.isEmpty) return null;

    var excel = Excel.createExcel();
    String sheetName = "Item Masterfile";
    excel.rename("Sheet1", sheetName);
    Sheet sheet = excel[sheetName];

    // Add Headers — matching template headers exactly
    sheet.appendRow([
      TextCellValue('item code'),
      TextCellValue('item name'),
      TextCellValue('description'),
      TextCellValue('price'),
      TextCellValue('class'),
      TextCellValue('category'),
      TextCellValue('quantity'),
    ]);

    // Add data rows
    for (var item in items) {
      sheet.appendRow([
        TextCellValue(item['itemCode']?.toString() ?? ''),
        TextCellValue(item['itemName']?.toString() ?? ''),
        TextCellValue(item['description']?.toString() ?? ''),
        TextCellValue(item['price']?.toString() ?? ''),
        TextCellValue(item['itemClass']?.toString() ?? ''),
        TextCellValue(item['category']?.toString() ?? ''),
        TextCellValue(item['quantity']?.toString() ?? ''),
      ]);
    }

    var encodedBytes = excel.encode();
    if (encodedBytes == null) return null;
    return _saveFile(Uint8List.fromList(encodedBytes), 'item_masterfile_data.xlsx');
  }

  /// Downloads count results from server as Excel
  Future<String?> downloadCountResults({String? storeCode, String? rack}) async {
    final counts = await ApiService.getCountResults(storeCode: storeCode, rack: rack);
    if (counts == null || counts.isEmpty) return null;

    var excel = Excel.createExcel();
    String sheetName = "Count Results";
    excel.rename("Sheet1", sheetName);
    Sheet sheet = excel[sheetName];

    // Add Headers
    sheet.appendRow([
      TextCellValue('store code'),
      TextCellValue('rack'),
      TextCellValue('item code'),
      TextCellValue('barcode'),
      TextCellValue('item name'),
      TextCellValue('quantity counted'),
      TextCellValue('counted at'),
      TextCellValue('counted by'),
      TextCellValue('posted at'),
    ]);

    // Add data rows
    for (var c in counts) {
      sheet.appendRow([
        TextCellValue(c['storeCode']?.toString() ?? ''),
        TextCellValue(c['rack']?.toString() ?? ''),
        TextCellValue(c['itemCode']?.toString() ?? ''),
        TextCellValue(c['barcode']?.toString() ?? ''),
        TextCellValue(c['itemName']?.toString() ?? ''),
        TextCellValue(c['quantityCounted']?.toString() ?? ''),
        TextCellValue(c['countedAt']?.toString() ?? ''),
        TextCellValue(c['countedBy']?.toString() ?? ''),
        TextCellValue(c['postedAt']?.toString() ?? ''),
      ]);
    }

    var encodedBytes = excel.encode();
    if (encodedBytes == null) return null;
    final filename = storeCode != null 
        ? 'count_results_$storeCode${rack != null ? '_$rack' : ''}.xlsx'
        : 'count_results_all.xlsx';
    return _saveFile(Uint8List.fromList(encodedBytes), filename);
  }

  /// Syncs count results from server
  Future<Map<String, dynamic>> syncCountResults({String? storeCode, String? rack}) async {
    try {
      final counts = await ApiService.getCountResults(storeCode: storeCode, rack: rack);
      if (counts == null || counts.isEmpty) {
        return {'success': false, 'message': 'No count results available'};
      }
      return {
        'success': true,
        'message': 'Count results synced successfully (${counts.length} records)',
        'data': counts,
      };
    } catch (e) {
      debugPrint('AdminService syncCountResults error: $e');
      return {'success': false, 'message': 'Sync failed. Check console for details.'};
    }
  }

  // ==================== UPLOADS FROM EXCEL ====================

  /// Opens file picker to select Store Excel and uploads to server
  Future<Map<String, dynamic>> uploadStoresFromExcel() async {
    final data = await _pickAndParseExcel();
    if (data.isEmpty) {
      return {'success': false, 'message': 'No data selected or file is empty'};
    }

    // Map Excel columns to API expected format — matching template headers
    final mappedData = data.map((row) {
      final activeVal = row['active']?.toString().toLowerCase().trim() ?? 'true';
      final isActive = activeVal == 'true' || activeVal == 'yes' || activeVal == '1' || activeVal == 'active';
      return {
        'storeCode': row['store code'] ?? row['store_code'] ?? row['storeCode'] ?? '',
        'storeName': row['store name'] ?? row['storeName'] ?? '',
        'location': row['location'] ?? '',
        'rackCount': int.tryParse(row['rack count']?.toString() ?? row['rack']?.toString() ?? '0') ?? 0,
        'isActive': isActive,
      };
    }).where((s) => s['storeCode'].toString().isNotEmpty).toList();

    if (mappedData.isEmpty) {
      return {'success': false, 'message': 'No valid store data found. Ensure columns: store code, store name, location, rack count, active'};
    }

    final success = await ApiService.uploadStores(mappedData);
    return {
      'success': success,
      'message': success ? 'Stores synced successfully (${mappedData.length} records)' : 'Failed to sync stores',
    };
  }

  /// Opens file picker to select Item Excel and uploads to server
  Future<Map<String, dynamic>> uploadItemsFromExcel() async {
    final data = await _pickAndParseExcel();
    if (data.isEmpty) {
      return {'success': false, 'message': 'No data selected or file is empty'};
    }

    // Map Excel columns to API expected format — matching template headers
    final mappedData = data.map((row) {
      return {
        'itemCode': row['item code'] ?? row['item_code'] ?? row['itemCode'] ?? '',
        'barcode': row['barcode'] ?? row['itemCode'] ?? '',
        'name': row['item name'] ?? row['itemName'] ?? row['name'] ?? '',
        'description': row['description'] ?? '',
        'price': double.tryParse(row['price']?.toString() ?? '0') ?? 0.0,
        'class': row['class'] ?? row['itemClass'] ?? '',
        'category': row['category'] ?? '',
        'quantity': int.tryParse(row['quantity']?.toString() ?? '0') ?? 0,
      };
    }).where((i) => i['itemCode'].toString().isNotEmpty).toList();

    if (mappedData.isEmpty) {
      return {'success': false, 'message': 'No valid item data found. Ensure columns: item code, item name, description, price, class, category, quantity'};
    }

    final success = await ApiService.uploadItems(mappedData);
    return {
      'success': success,
      'message': success ? 'Items uploaded successfully (${mappedData.length} records)' : 'Failed to upload items',
    };
  }

  // ==================== SYNC OPERATIONS ====================

  /// Syncs stores from server
  Future<Map<String, dynamic>> syncStores() async {
    try {
      final data = await ApiService.syncData();
      if (data == null || data['stores'] == null) {
        return {'success': false, 'message': 'Failed to sync stores from server'};
      }
      return {
        'success': true,
        'message': 'Stores synced successfully (${data['stores'].length} records)',
        'data': data['stores'],
      };
    } catch (e) {
      debugPrint('AdminService sync error: $e');
      return {'success': false, 'message': 'Sync failed. Check console.'};
    }
  }

  /// Syncs items from server
  Future<Map<String, dynamic>> syncItems() async {
    try {
      final data = await ApiService.syncData();
      if (data == null || data['items'] == null) {
        return {'success': false, 'message': 'Failed to sync items from server'};
      }
      return {
        'success': true,
        'message': 'Items synced successfully (${data['items'].length} records)',
        'data': data['items'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Sync error: $e'};
    }
  }

  // ==================== PRIVATE HELPERS ====================

  /// Opens a file picker to select an Excel file and parses its content into a List.
  Future<List<Map<String, dynamic>>> _pickAndParseExcel() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return [];

    Uint8List? bytes = result.files.first.bytes;

    // On non-web platforms, if bytes are null, read from path
    if (bytes == null && !kIsWeb && result.files.first.path != null) {
      bytes = await File(result.files.first.path!).readAsBytes();
    }

    if (bytes == null) return [];

    var excel = Excel.decodeBytes(bytes);
    List<Map<String, dynamic>> importedData = [];

    for (var table in excel.tables.keys) {
      var rows = excel.tables[table]!.rows;
      if (rows.isEmpty) continue;

      // Use the first row as map keys
      var headers = rows.first.map((cell) => cell?.value?.toString() ?? '').toList();
      if (headers.isEmpty) continue;

      for (int i = 1; i < rows.length; i++) {
        var row = rows[i];
        Map<String, dynamic> rowData = {};
        for (int j = 0; j < headers.length; j++) {
          if (headers[j].isEmpty) continue;
          // Extract the value from the CellValue object
          rowData[headers[j]] = row.length > j ? row[j]?.value?.toString() : '';
        }
        importedData.add(rowData);
      }
    }
    return importedData;
  }

  /// Saves file bytes to disk (mobile/desktop) or triggers browser download (web)
  Future<String?> _saveFile(Uint8List bytes, String filename) async {
    // Skip web download for mobile emulator - saves to documents directory
    final directory = await getApplicationDocumentsDirectory();
    final path = "${directory.path}/$filename";
    final file = File(path);
    await file.writeAsBytes(bytes);
    debugPrint('File saved to: $path');
    return path;
  }
}

