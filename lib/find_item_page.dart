import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'barcode_scanner_page.dart';
import 'count_information_page.dart';
import 'store_list_page.dart';
import 'admin_controls_page.dart';
import 'view_results_page.dart';
import 'services/api_service.dart';

class FindItemPage extends StatefulWidget {
  final GlobalKey? usersKey;
  const FindItemPage({super.key, this.usersKey});

  @override
  State<FindItemPage> createState() => _FindItemPageState();
}

class _FindItemPageState extends State<FindItemPage> {
  bool _isStoreMenuOpen = false;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();
  List<dynamic> _items = [];
  List<dynamic> _filteredItems = [];
  bool _isLoading = false;
  bool _hasSearched = false;

  // Pagination
  int _currentPage = 1;
  final int _itemsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _loadAllItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  Future<void> _lookupBarcode() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      final item = await ApiService.lookupItemByBarcode(barcode);
      if (item != null) {
        setState(() {
          _filteredItems = [item];
          _items = [item];
          _currentPage = 1;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Found: ${item['itemName']}'), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item not found'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      debugPrint('Barcode lookup error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  int get _totalPages {
    if (_filteredItems.isEmpty) return 1;
    return ((_filteredItems.length - 1) / _itemsPerPage).floor() + 1;
  }

  List<dynamic> get _pagedItems {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredItems.length) return [];
    return _filteredItems.sublist(startIndex, endIndex.clamp(0, _filteredItems.length));
  }

  void _goToPage(int page) {
    if (page < 1 || page > _totalPages) return;
    setState(() => _currentPage = page);
  }

  void _goToPreviousPage() => _goToPage(_currentPage - 1);
  void _goToNextPage() => _goToPage(_currentPage + 1);

Future<void> _loadAllItems() async {
    setState(() => _isLoading = true);
    try {
      final items = await ApiService.searchItems('');
      setState(() {
        _items = items;
        _filteredItems = items;
        _hasSearched = true;
        _currentPage = 1;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load items: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

Future<void> _searchItems(String query) async {
    if (query.isEmpty) {
      setState(() {
        _filteredItems = _items;
        _currentPage = 1;
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      final items = await ApiService.searchItems(query);
      setState(() {
        _filteredItems = items;
        _hasSearched = true;
        _currentPage = 1;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Search failed: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

Timer? _debounce;
  
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _searchItems(value);
    });
    
    if (value.isEmpty) {
      setState(() {
        _filteredItems = _items;
        _currentPage = 1;
      });
    }
  }



@override
  Widget build(BuildContext context) {
    final bool hasItems = _filteredItems.isNotEmpty;
    final bool hasMultiplePages = _totalPages > 1;

    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      drawer: _buildSideNav(context),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF434343), Color(0xFF000000)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: Builder(
              builder: (innerContext) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.white, size: 30),
                onPressed: () => Scaffold.of(innerContext).openDrawer(),
              ),
            ),
            title: const Text("Find Item",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                icon: const Icon(Icons.sync, color: Colors.white),
                onPressed: _loadAllItems, 
              ),
              if (hasItems)
                Padding(
                  padding: const EdgeInsets.only(right: 20, top: 20),
                  child: Text("Page $_currentPage / $_totalPages",
                    style: const TextStyle(color: Colors.white70, fontSize: 14)),
                )
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(15.0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black),
                    ),
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        suffixIcon: Icon(Icons.search, color: Colors.black),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        hintText: 'Search items...',
                      ),
                      onChanged: _onSearchChanged,
onSubmitted: (value) => _searchItems(value),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 150,
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _barcodeController,
                            decoration: InputDecoration(
                              hintText: 'Barcode',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.qr_code),
                          onPressed: _lookupBarcode,
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                ),
                if (hasMultiplePages) ...[
                  const SizedBox(width: 10),
                  _buildNavButton("Prev", Colors.grey, _currentPage > 1 ? _goToPreviousPage : null),
                  const SizedBox(width: 10),
                  _buildNavButton("Next", const Color(0xFF333333), _currentPage < _totalPages ? _goToNextPage : null),
                ],
              ],
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: CircularProgressIndicator(),
            )
          else if (_filteredItems.isEmpty && _hasSearched)
            const Expanded(
              child: Center(
                child: Text(
                  'No items found.\nUpload items via Admin Controls > Item Masterfile.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
              ),
            )
          else if (hasItems)
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.70,
                      ),
                      itemCount: _pagedItems.length,
                      itemBuilder: (context, index) => _buildItemCard(_pagedItems[index]),
                    ),
                  ),
                  // Bottom pagination bar
                  if (hasMultiplePages)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(top: BorderSide(color: Colors.grey.shade300)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left),
                            onPressed: _currentPage > 1 ? _goToPreviousPage : null,
                          ),
                          Text(
                            "$_currentPage / $_totalPages",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right),
                            onPressed: _currentPage < _totalPages ? _goToNextPage : null,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            )
          else
            const Expanded(
              child: Center(
                child: Text(
                  'Start typing to search items...',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSideNav(BuildContext context) {
    return Drawer(
      child: Container(
        color: const Color(0xFF2D2D2D),
        child: Column(
          children: [
            const SizedBox(height: 50),
            _drawerItem(Icons.store, "Store", onTap: () {
              setState(() => _isStoreMenuOpen = !_isStoreMenuOpen);
            }),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              height: _isStoreMenuOpen ? 60 : 0,
              width: double.infinity,
              padding: const EdgeInsets.only(left: 60),
              child: _isStoreMenuOpen ? SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Row(
                  children: [
                    _buildStatusButton("ACTIVE", Colors.green, () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(
                          builder: (context) => const StoreListPage(status: "ACTIVE", themeColor: Colors.green)));
                    }),
                    const SizedBox(width: 10),
                    _buildStatusButton("CLOSED", Colors.red, () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(
                          builder: (context) => const StoreListPage(status: "CLOSED", themeColor: Colors.red)));
                    }),
                  ],
                ),
              ) : null,
            ),
            _drawerItem(Icons.smartphone, "Mobile Users", onTap: () {
              Navigator.pop(context);
              Navigator.pop(context, "scroll_to_users");
            }),
            _drawerItem(Icons.inventory, "Find Item", onTap: () => Navigator.pop(context)),
            _drawerItem(Icons.assignment, "Count", onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CountInformationPage()),
              );
            }),
_drawerItem(Icons.bar_chart, "View Results", onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(
                builder: (context) => ViewResultsPage(
                  area: '',
                  rackNo: '',
                ),
              ));
            }),
            _drawerItem(Icons.settings, "Admin Controls", onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdminControlsPage()),
              );
            }),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4A5A70),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Colors.white, width: 1),
                ),
                child: Image.asset(
                  'assets/denim logo.jpg',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Text("DenimHub", textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold));
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String title, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4A4A4A), Color(0xFF8B8B8B), Color(0xFF2E2E2E)],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.white38, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 30),
              const SizedBox(width: 15),
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusButton(String label, Color buttonColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: buttonColor,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 2, offset: const Offset(0, 2)),
          ],
        ),
        child: Stack(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton(String label, Color color, VoidCallback? onTap) {
    final bool isEnabled = onTap != null;
    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: isEnabled ? color : Colors.grey.shade400,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isEnabled ? Colors.white : Colors.grey.shade600,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(dynamic item) {
    final barcode = item['barcode']?.toString() ?? item['itemCode']?.toString() ?? 'N/A';
    final itemName = item['itemName']?.toString() ?? 'Unknown Item';
    final price = item['price'] != null ? '₱${item['price']}' : 'N/A';
    final category = item['category']?.toString() ?? 'N/A';

    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: barcode));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Barcode $barcode copied!'), backgroundColor: Colors.green),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFE6E2D3),
          border: Border.all(color: Colors.grey),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(2, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item Icon Header with Scanner Button
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFF2D5A5A),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: const Center(
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.checkroom, size: 20, color: Colors.black54),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 20),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BarcodeScannerPage(
                            storeCode: 'TEMP', 
                            rack: 'TEMP',
                          ),
                        ),
                      );
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            // Item Details with Barcode Number
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemName,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        barcode,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text("Price: $price", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: Color(0xFF2D5A5A))),
                    Text("Category: $category", style: const TextStyle(fontSize: 10, color: Color.fromARGB(255, 0, 0, 0))),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

