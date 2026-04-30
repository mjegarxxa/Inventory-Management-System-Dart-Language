import 'package:excel/excel.dart';

class ExcelHelper {
  /// Generates the bytes for the Store Masterfile template
  /// Matches DB schema: StoreCode, StoreName, Location, RackCount, IsActive
  static List<int>? generateStoreTemplate() {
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

    // Add sample data rows
    sheet.appendRow([
      TextCellValue('STR001'),
      TextCellValue('Main Branch'),
      TextCellValue('Downtown'),
      TextCellValue('15'),
      TextCellValue('true'),
    ]);
    sheet.appendRow([
      TextCellValue('STR002'),
      TextCellValue('Mall Outlet'),
      TextCellValue('SM Megamall'),
      TextCellValue('8'),
      TextCellValue('true'),
    ]);
    sheet.appendRow([
      TextCellValue('STR003'),
      TextCellValue('Warehouse'),
      TextCellValue('Industrial Zone'),
      TextCellValue('25'),
      TextCellValue('false'),
    ]);

    return excel.encode();
  }

  /// Generates the bytes for the Item Masterfile template
  /// Matches DB schema: ItemCode, ItemName, Description, ItemClass, Category, Price, Quantity
  static List<int>? generateItemTemplate() {
    var excel = Excel.createExcel();
    String sheetName = "Item Masterfile";
    excel.rename("Sheet1", sheetName);
    Sheet sheet = excel[sheetName];

    // Add Headers — matching database schema exactly
    sheet.appendRow([
      TextCellValue('item code'),
      TextCellValue('barcode'),
      TextCellValue('item name'),
      TextCellValue('description'),
      TextCellValue('item class'),
      TextCellValue('category'),
      TextCellValue('price'),
      TextCellValue('quantity'),
    ]);

    // Add sample data rows
    sheet.appendRow([
      TextCellValue('ITM001'),
      TextCellValue('123456789012'),
      TextCellValue('Blue Denim Jacket'),
      TextCellValue('Premium quality denim jacket in blue'),
      TextCellValue('Apparel'),
      TextCellValue('Jackets'),
      TextCellValue('1299.00'),
      TextCellValue('50'),
    ]);
    sheet.appendRow([
      TextCellValue('ITM002'),
      TextCellValue('123456789013'),
      TextCellValue('Slim Fit Jeans'),
      TextCellValue('Dark wash slim fit jeans'),
      TextCellValue('Apparel'),
      TextCellValue('Pants'),
      TextCellValue('899.00'),
      TextCellValue('120'),
    ]);
    sheet.appendRow([
      TextCellValue('ITM003'),
      TextCellValue('123456789014'),
      TextCellValue('Denim Skirt'),
      TextCellValue('A-line denim skirt, mid-length'),
      TextCellValue('Apparel'),
      TextCellValue('Skirts'),
      TextCellValue('749.00'),
      TextCellValue('75'),
    ]);

    return excel.encode();
  }
}
