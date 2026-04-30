import 'package:flutter/material.dart';
import 'barcode_scanner_page.dart';
import 'dashboard_page.dart';
import 'services/api_service.dart';

class StoreListPage extends StatefulWidget {
  final String status;
  final Color themeColor;

  const StoreListPage({
    super.key, 
    required this.status, 
    required this.themeColor
  });

  @override
  State<StoreListPage> createState() => _StoreListPageState();
}

class _StoreListPageState extends State<StoreListPage> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _stores = [];
  List<dynamic> _filteredStores = [];
  bool _isLoading = false;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStores() async {
    setState(() => _isLoading = true);
    try {
      final stores = await ApiService.searchStores('');
      setState(() {
        // Filter by status if needed (active/closed)
        _stores = stores;
        _filteredStores = stores;
        _hasSearched = true;
      });
    } catch (e) {
      print('Load stores error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchStores(String query) async {
    if (query.isEmpty) {
      setState(() => _filteredStores = _stores);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final stores = await ApiService.searchStores(query);
      setState(() {
        _filteredStores = stores;
        _hasSearched = true;
      });
    } catch (e) {
      print('Search stores error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String value) {
    if (value.isEmpty) {
      setState(() => _filteredStores = _stores);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Column(
        children: [
          // --- TOP BAR ---
          _buildTopBar(context),
          
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.status,
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  if (_isLoading)
                    const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_filteredStores.isEmpty && _hasSearched)
                    const Expanded(
                      child: Center(
                        child: Text(
                          'No stores found.\nUpload stores via Admin Controls > Masterfile.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black, fontSize: 16),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: _filteredStores.length,
                        itemBuilder: (context, index) {
                          final store = _filteredStores[index];
                          return _buildStoreTile(store, index + 1);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color.fromARGB(255, 214, 16, 1),
        child: const Icon(Icons.qr_code_scanner, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const BarcodeScannerPage(
                storeCode: 'UNKNOWN',
                rack: 'UNKNOWN',
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 40, bottom: 10, left: 10, right: 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF434343), Color(0xFF000000)],
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.reply, color: Colors.white, size: 35),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const DashboardPage()),
              );
            },
          ),
          const Text("Stores", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(width: 15),
          Expanded(
            child: SizedBox(
              height: 35,
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search stores...',
                  hintStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                  fillColor: Colors.white24,
                  filled: true,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search, color: Colors.white, size: 20),
                    onPressed: () => _searchStores(_searchController.text.trim()),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(2), 
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                ),
                onChanged: _onSearchChanged,
                onSubmitted: _searchStores,
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStoreTile(dynamic store, int number) {
    final storeName = store['storeName']?.toString() ?? 'Store $number';
    final storeCode = store['storeCode']?.toString() ?? 'N/A';
    final location = store['location']?.toString() ?? '';
    final rackCount = store['rackCount']?.toString() ?? '0';
    final isActive = store['isActive'] ?? true;

    // Filter by status if this page is for ACTIVE or CLOSED
    if (widget.status == "ACTIVE" && !isActive) return const SizedBox.shrink();
    if (widget.status == "CLOSED" && isActive) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      height: 100,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [widget.themeColor.withOpacity(0.1), widget.themeColor.withOpacity(0.4)],
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.grey.shade400),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(2, 2))],
      ),
      child: Row(
        children: [
          const SizedBox(width: 20),
          const CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            child: Icon(Icons.store, size: 30, color: Colors.black87),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(storeName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text("Code: $storeCode", style: const TextStyle(fontSize: 12, color: Color.fromARGB(255, 0, 0, 0))),
                if (location.isNotEmpty)
                  Text(location, style: const TextStyle(fontSize: 11, color: Color.fromARGB(255, 0, 0, 0))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text("Racks: $rackCount", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
