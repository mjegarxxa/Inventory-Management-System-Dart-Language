import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';

class BarcodeScannerPage extends StatefulWidget {
  final String storeCode;
  final String rack;

  const BarcodeScannerPage({
    super.key,
    required this.storeCode,
    required this.rack,
  });

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  final MobileScannerController controller = MobileScannerController();
  List<Map<String, dynamic>> scannedItems = [];
  bool _isLoading = false;
  bool _isScanning = true;
  final TextEditingController _manualBarcodeController = TextEditingController();
  String _currentUser = 'mobile_user';

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final username = await AuthService.getCurrentUsername();
    if (username != null && username.isNotEmpty) {
      setState(() => _currentUser = username);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    _manualBarcodeController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _lookupAndAddItem(String barcode) async {
    if (barcode.isEmpty) return;

    setState(() {
      _isLoading = true;
      _isScanning = false;
    });

    try {
      final existingIndex = scannedItems.indexWhere((item) => item['barcode'] == barcode || item['itemCode'] == barcode);
      if (existingIndex >= 0) {
        _showQuantityDialog(scannedItems[existingIndex], existingIndex);
        return;
      }

      final item = await ApiService.lookupItemByBarcode(barcode);

      if (item != null) {
        _showQuantityDialog({
          'itemCode': item['itemCode'] ?? barcode,
          'barcode': barcode,
          'itemName': item['itemName'] ?? 'Unknown Item',
          'description': item['description'] ?? '',
          'price': item['price']?.toString() ?? '0',
          'quantity': 1,
        }, null);
      } else {
        _showManualItemDialog(barcode);
      }
    } catch (e) {
      _showSnackBar('Error looking up item: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showQuantityDialog(Map<String, dynamic> item, int? existingIndex) {
    int quantity = item['quantity'] ?? 1;
    final TextEditingController qtyController = TextEditingController(text: quantity.toString());

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(existingIndex != null ? 'Update Quantity' : 'Add Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Item: ${item['itemName'] ?? 'Unknown'}'),
            Text('Code: ${item['itemCode'] ?? item['barcode']}'),
            if (item['description'] != null && item['description'].toString().isNotEmpty)
              Text('Desc: ${item['description']}'),
            const SizedBox(height: 20),
            const Text('Quantity:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle, color: Colors.red),
                  onPressed: () {
                    int current = int.tryParse(qtyController.text) ?? 1;
                    if (current > 1) {
                      qtyController.text = (current - 1).toString();
                    }
                  },
                ),
                Expanded(
                  child: TextField(
                    controller: qtyController,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: Colors.green),
                  onPressed: () {
                    int current = int.tryParse(qtyController.text) ?? 0;
                    qtyController.text = (current + 1).toString();
                  },
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _isScanning = true);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final qty = int.tryParse(qtyController.text) ?? 1;
              if (qty < 1) {
                _showSnackBar('Quantity must be at least 1', isError: true);
                return;
              }

              Navigator.pop(context);
              setState(() => _isLoading = true);

              final result = await ApiService.addCount({
                'storeCode': widget.storeCode,
                'rack': widget.rack,
                'itemCode': item['itemCode'] ?? item['barcode'],
                'barcode': item['barcode'],
                'itemName': item['itemName'] ?? 'Unknown Item',
                'quantityCounted': qty,
                'countedBy': _currentUser,
              });

              setState(() => _isLoading = false);

              if (result['success'] == true) {
                if (existingIndex != null) {
                  setState(() {
                    scannedItems[existingIndex]['quantity'] = qty;
                  });
                } else {
                  setState(() {
                    scannedItems.insert(0, {
                      ...item,
                      'quantity': qty,
                    });
                  });
                }
                _showSnackBar(result['message'] ?? 'Item counted successfully');
              } else {
                _showSnackBar(result['message'] ?? 'Failed to save count', isError: true);
              }

              setState(() => _isScanning = true);
            },
            child: Text(existingIndex != null ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }

  void _showManualItemDialog(String barcode) {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController qtyController = TextEditingController(text: '1');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Item Not Found'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Barcode: $barcode'),
            const SizedBox(height: 10),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Item Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: qtyController,
              decoration: const InputDecoration(
                labelText: 'Quantity',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _isScanning = true);
            },
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () async {
              final qty = int.tryParse(qtyController.text) ?? 1;
              final name = nameController.text.trim();

              if (name.isEmpty) {
                _showSnackBar('Please enter item name', isError: true);
                return;
              }

              Navigator.pop(context);
              setState(() => _isLoading = true);

              final result = await ApiService.addCount({
                'storeCode': widget.storeCode,
                'rack': widget.rack,
                'itemCode': barcode,
                'barcode': barcode,
                'itemName': name,
                'quantityCounted': qty,
                'countedBy': _currentUser,
              });

              setState(() => _isLoading = false);

              if (result['success'] == true) {
                setState(() {
                  scannedItems.insert(0, {
                    'itemCode': barcode,
                    'barcode': barcode,
                    'itemName': name,
                    'quantity': qty,
                  });
                });
                _showSnackBar('Item added successfully');
              } else {
                _showSnackBar(result['message'] ?? 'Failed to save', isError: true);
              }

              setState(() => _isScanning = true);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteItem(int index) async {
    setState(() {
      scannedItems.removeAt(index);
    });
    _showSnackBar('Item removed from session');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF434343), Color(0xFF000000)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.reply, color: Colors.white),
          onPressed: () => Navigator.pop(context, scannedItems),
        ),
        title: const Text(
          "Scan Barcode",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on, color: Colors.yellow),
            onPressed: () => controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                color: Colors.black87,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('Store: ${widget.storeCode}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    Text('Rack: ${widget.rack}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Stack(
                  children: [
                    if (_isScanning)
                      MobileScanner(
                        controller: controller,
                        onDetect: (capture) {
                          final List<Barcode> barcodes = capture.barcodes;
                          for (final barcode in barcodes) {
                            final String? code = barcode.rawValue;
                            if (code != null && code.isNotEmpty) {
                              _lookupAndAddItem(code);
                              break;
                            }
                          }
                        },
                      )
                    else
                      Container(
                        color: Colors.black,
                        child: const Center(
                          child: Text(
                            'Scanner Paused - Entering Item',
                            style: TextStyle(color: Colors.white, fontSize: 18),
                          ),
                        ),
                      ),
                    Center(
                      child: Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const Center(
                      child: Divider(
                        color: Color.fromARGB(255, 247, 47, 33),
                        thickness: 2,
                        indent: 60,
                        endIndent: 60,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                color: Colors.white,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _manualBarcodeController,
                        decoration: const InputDecoration(
                          hintText: 'Enter barcode manually',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10),
                        ),
                        keyboardType: TextInputType.text,
                        onSubmitted: (value) {
                          if (value.isNotEmpty) {
                            _lookupAndAddItem(value.trim());
                            _manualBarcodeController.clear();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        final value = _manualBarcodeController.text.trim();
                        if (value.isNotEmpty) {
                          _lookupAndAddItem(value);
                          _manualBarcodeController.clear();
                        }
                      },
                      child: const Text('Go'),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 1,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Counted Items",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                            Text(
                              "${scannedItems.length} items",
                              style: const TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                      Expanded(
                        child: scannedItems.isEmpty
                            ? const Center(
                                child: Text(
                                  'No items scanned yet',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.builder(
                                itemCount: scannedItems.length,
                                itemBuilder: (context, index) {
                                  final item = scannedItems[index];
                                  return ListTile(
                                    leading: const Icon(Icons.qr_code_scanner),
                                    title: Text(
                                      item['itemName'] ?? 'Unknown',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text('${item['itemCode'] ?? item['barcode']}'),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.shade100,
                                            borderRadius: BorderRadius.circular(15),
                                          ),
                                          child: Text(
                                            'Qty: ${item['quantity']}',
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                          onPressed: () => _deleteItem(index),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
