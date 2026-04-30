import 'package:flutter/material.dart';
import 'services/api_service.dart';

/// Simple store model used by this page
class Store {
  final String name;
  final String code;
  final String location;

  Store(this.name, this.code, this.location);
}

class StoreSelectionPage extends StatefulWidget {
  const StoreSelectionPage({super.key});

  @override
  State<StoreSelectionPage> createState() => _StoreSelectionPageState();
}

class _StoreSelectionPageState extends State<StoreSelectionPage> {
  Store? selectedStore;
  List<dynamic> _stores = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  Future<void> _loadStores() async {
    setState(() => _isLoading = true);
    try {
      final stores = await ApiService.searchStores('');
      setState(() {
        _stores = stores;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load stores: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.black,
        title: const Text(
          "Select Store",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton(
              onPressed: () {
                if (selectedStore != null) {
                  Navigator.pop(context, selectedStore);
                }
              },
              style: TextButton.styleFrom(backgroundColor: Colors.black),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 1),
                ),
                child: const Text(
                  "PIN STORE",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              : _stores.isEmpty
                  ? const Center(
                      child: Text(
                        'No stores found.\nUpload stores via Admin Controls > Masterfile.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _stores.length,
                      itemBuilder: (context, index) {
                        final storeData = _stores[index];
                        final store = Store(
                          storeData['storeName'] ?? 'Unknown Store',
                          storeData['storeCode'] ?? '',
                          storeData['location'] ?? '',
                        );
                        final isSelected = selectedStore != null &&
                            selectedStore!.code == store.code;

                        return GestureDetector(
                          onTap: () => setState(() => selectedStore = store),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5DC),
                              border: Border.all(
                                color: isSelected ? Colors.blueAccent : Colors.black,
                                width: isSelected ? 3 : 1,
                              ),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(2, 2)),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.teal, width: 2),
                                  ),
                                  child: const Icon(Icons.storefront, color: Colors.teal, size: 35),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        store.name,
                                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "Store Code: ${store.code}",
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        "Location: ${store.location}",
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
