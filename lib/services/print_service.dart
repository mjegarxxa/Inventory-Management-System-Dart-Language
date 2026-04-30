import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'api_service.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class PrintService {
  /// Store Masterfile Report - thermal or full A4
  static Future<pw.Document> generateStoreReport({bool isThermal = false}) async {
    List<dynamic> stores = [];
    try {
      stores = await ApiService.getStoresForExport() ?? [];
    } catch (e) {
      debugPrint('Store report API error: $e');
    }

    final doc = pw.Document();

    final pageFormat = isThermal ? PdfPageFormat.roll80 : PdfPageFormat.a4;
    final margin = isThermal ? const pw.EdgeInsets.all(8) : const pw.EdgeInsets.all(32);
    final fontSizeHeader = isThermal ? 16.0 : 28.0;
    final fontSizeTitle = isThermal ? 12.0 : 18.0;
    final fontSizeSub = isThermal ? 10.0 : 14.0;
    final fontSizeData = isThermal ? 10.0 : 12.0;
    final fontSizeTotal = isThermal ? 12.0 : 20.0;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: margin,
        build: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text('DENIMHUB IMS', 
                      style: pw.TextStyle(fontSize: fontSizeHeader, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text(isThermal ? 'STORES' : 'STORE MASTERFILE REPORT',
                      style: pw.TextStyle(fontSize: fontSizeTitle, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 2),
                    pw.Text(DateTime.now().toString().substring(0, 16),
                      style: pw.TextStyle(fontSize: fontSizeSub)),
                    pw.SizedBox(height: 12),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),
              if (stores.isEmpty)
                pw.Expanded(child: pw.Center(child: pw.Text('No stores - check server connection', style: pw.TextStyle(fontSize: fontSizeData))))
              else
                pw.Expanded(
                  child: pw.Table(
                    border: pw.TableBorder.all(color: PdfColors.grey400),
                    defaultColumnWidth: const pw.FlexColumnWidth(),
                    children: <pw.TableRow>[
                      if (!isThermal) pw.TableRow(
                        decoration: pw.BoxDecoration(color: PdfColors.blue200),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('Store Code', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('Name', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('Rack', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          ),
                        ],
                      ),
                      ...stores.take(isThermal ? 20 : stores.length).map((store) => pw.TableRow(
                        children: [
                          pw.Padding(
                            padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(8),
                            child: pw.Text(store['storeCode']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData)),
                          ),
                          pw.Padding(
                            padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(8),
                            child: pw.Text(store['storeName']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData)),
                          ),
                          pw.Padding(
                            padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(8),
                            child: pw.Text(store['rackCount']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData)),
                          ),
                        ],
                      )),
                    ],
                  ),
                ),
              pw.Container(
                alignment: isThermal ? pw.Alignment.centerRight : pw.Alignment.center,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                ),
                child: pw.Text(
                  'Total: ${stores.length} stores',
                  style: pw.TextStyle(
                    fontSize: fontSizeTotal, 
                    fontWeight: pw.FontWeight.bold
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc;
  }

  /// Item Masterfile Report - thermal or full A4
  static Future<pw.Document> generateItemReport({bool isThermal = false}) async {
    List<dynamic> items = [];
    try {
      items = await ApiService.getItemsForExport() ?? [];
    } catch (e) {
      debugPrint('Item report API error: $e');
    }

    final doc = pw.Document();

    final pageFormat = isThermal ? PdfPageFormat.roll80 : PdfPageFormat.a4;
    final margin = isThermal ? const pw.EdgeInsets.all(8) : const pw.EdgeInsets.all(32);
    final fontSizeHeader = isThermal ? 16.0 : 28.0;
    final fontSizeTitle = isThermal ? 12.0 : 18.0;
    final fontSizeSub = isThermal ? 10.0 : 14.0;
    final fontSizeData = isThermal ? 9.0 : 11.0;
    final fontSizeTotal = isThermal ? 12.0 : 20.0;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: margin,
        build: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text('DENIMHUB IMS', 
                      style: pw.TextStyle(fontSize: fontSizeHeader, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text(isThermal ? 'ITEMS' : 'ITEM MASTERFILE REPORT',
                      style: pw.TextStyle(fontSize: fontSizeTitle, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 2),
                    pw.Text(DateTime.now().toString().substring(0, 16),
                      style: pw.TextStyle(fontSize: fontSizeSub)),
                    pw.SizedBox(height: 12),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),
              if (items.isEmpty)
                pw.Expanded(child: pw.Center(child: pw.Text('No items - check server connection', style: pw.TextStyle(fontSize: fontSizeData))))
              else
                pw.Expanded(
                  child: pw.Table(
                    border: pw.TableBorder.all(color: PdfColors.grey400),
                    defaultColumnWidth: const pw.FlexColumnWidth(1),
                    children: <pw.TableRow>[
                      pw.TableRow(
                        decoration: pw.BoxDecoration(color: PdfColors.green200),
                        children: [
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('Item Code', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('Name', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('Price', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('Category', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
                          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('Qty', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
                        ],
                      ),
                      ...items.take(isThermal ? 25 : items.length).map((item) => pw.TableRow(
                        children: [
                          pw.Padding(padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4), child: pw.Text(item['itemCode']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData))),
                          pw.Padding(padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4), child: pw.Text(item['itemName']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData))),
                          pw.Padding(padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4), child: pw.Text(item['price']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData))),
                          pw.Padding(padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4), child: pw.Text(item['category']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData))),
                          pw.Padding(padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4), child: pw.Text(item['quantity']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData))),
                        ],
                      )),
                    ],
                  ),
                ),
              pw.Container(
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                ),
                child: pw.Text(
                  'Total: ${items.length} items',
                  style: pw.TextStyle(
                    fontSize: fontSizeTotal, 
                    fontWeight: pw.FontWeight.bold
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc;
  }

  /// Count Report - thermal or full A4
  static Future<pw.Document> generateCountReport({bool isThermal = false}) async {
    List<dynamic> counts = [];
    try {
      counts = await ApiService.getCountResults() ?? [];
    } catch (e) {
      debugPrint('Count report API error: $e');
    }

    final doc = pw.Document();

    final pageFormat = isThermal ? PdfPageFormat.roll80 : PdfPageFormat.a4;
    final margin = isThermal ? const pw.EdgeInsets.all(8) : const pw.EdgeInsets.all(32);
    final fontSizeHeader = isThermal ? 16.0 : 28.0;
    final fontSizeTitle = isThermal ? 12.0 : 18.0;
    final fontSizeSub = isThermal ? 10.0 : 14.0;
    final fontSizeData = isThermal ? 9.0 : 11.0;
    final fontSizeTotal = isThermal ? 12.0 : 20.0;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: margin,
        build: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text('DENIMHUB IMS', 
                      style: pw.TextStyle(fontSize: fontSizeHeader, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text(isThermal ? 'COUNTS' : 'COUNT REPORT',
                      style: pw.TextStyle(fontSize: fontSizeTitle, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 2),
                    pw.Text(DateTime.now().toString().substring(0, 16), style: pw.TextStyle(fontSize: fontSizeSub)),
                    pw.SizedBox(height: 12),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),
              if (counts.isEmpty)
                pw.Expanded(child: pw.Center(child: pw.Text('No counts - check server connection', style: pw.TextStyle(fontSize: fontSizeData))))
              else
                pw.Expanded(
                  child: pw.Table(
                    border: pw.TableBorder.all(color: PdfColors.grey400),
                    defaultColumnWidth: const pw.FlexColumnWidth(),
                    children: <pw.TableRow>[
                      pw.TableRow(
                        decoration: pw.BoxDecoration(color: PdfColors.orange200),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text('Store', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text('Rack', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text('Item', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text('Qty', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                      ),
                      ...counts.take(isThermal ? 25 : counts.length).map((count) => pw.TableRow(
                        children: [
                          pw.Padding(
                            padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4),
                            child: pw.Text('${count['storeCode'] ?? ''} ${count['rack'] ?? ''}', style: pw.TextStyle(fontSize: fontSizeData)),
                          ),
                          pw.Padding(
                            padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4),
                            child: pw.Text(count['rack']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData)),
                          ),
                          pw.Padding(
                            padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4),
                            child: pw.Text('${count['itemCode'] ?? ''} ${count['itemName']?.toString().substring(0,15) ?? ''}', style: pw.TextStyle(fontSize: fontSizeData)),
                          ),
                          pw.Padding(
                            padding: isThermal ? const pw.EdgeInsets.all(2) : const pw.EdgeInsets.all(4),
                            child: pw.Text(count['quantityCounted']?.toString() ?? '', style: pw.TextStyle(fontSize: fontSizeData, fontWeight: pw.FontWeight.bold)),
                          ),
                        ],
                      )),
                    ],
                  ),
                ),
              pw.Container(
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                ),
                child: pw.Text(
                  'Total Counts: ${counts.length}',
                  style: pw.TextStyle(
                    fontSize: fontSizeTotal, 
                    fontWeight: pw.FontWeight.bold
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc;
  }

  // Legacy receipt methods
  static Future<pw.Document> generateStoreReceipt() => generateStoreReport(isThermal: true);
  static Future<pw.Document> generateItemReceipt() => generateItemReport(isThermal: true);
  static Future<pw.Document> generateCountReceipt() => generateCountReport(isThermal: true);
}

