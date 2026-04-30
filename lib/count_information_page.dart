import 'package:flutter/material.dart';
import 'find_item_page.dart';
import 'select_rack_page.dart';
import 'store_list_page.dart';
import 'barcode_scanner_page.dart';
import 'admin_controls_page.dart';
import 'view_results_page.dart';
import 'services/api_service.dart';

class CountInformationPage extends StatefulWidget {
  const CountInformationPage({super.key});

  @override
  State<CountInformationPage> createState() => _CountInformationPageState();
}

class _CountInformationPageState extends State<CountInformationPage> {
  final TextEditingController _storeController = TextEditingController();
  final TextEditingController _rackController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  bool _isStoreMenuOpen = false;
  bool _isLoading = false;
  List<dynamic> _sessionItems = [];
  List<dynamic> _filteredSessionItems = [];
  int _totalQuantity = 0;

  // Selected store info
  String _selectedStoreCode = '';
  String _selectedStoreName = '';
  int _selectedStoreRackCount = 0;

  @override
  void dispose() {
    _storeController.dispose();
    _rackController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _loadSessionItems() async {
    if (_storeController.text.isEmpty || _rackController.text.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      final items = await ApiService.getCountSession(
        _storeController.text,
        _rackController.text,
      );
      setState(() {
        _sessionItems = items ?? [];
        _filteredSessionItems = _sessionItems;
        _totalQuantity = _sessionItems.fold(0, (sum, item) => sum + (item['quantityCounted'] as int? ?? 0));
      });
    } catch (e) {
      print('Load session error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterSessionItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredSessionItems = _sessionItems;
      } else {
        final lowerQuery = query.toLowerCase();
        _filteredSessionItems = _sessionItems.where((item) {
          final itemName = (item['itemName'] ?? '').toString().toLowerCase();
          final itemCode = (item['itemCode'] ?? '').toString().toLowerCase();
          final barcode = (item['barcode'] ?? '').toString().toLowerCase();
          return itemName.contains(lowerQuery) || itemCode.contains(lowerQuery) || barcode.contains(lowerQuery);
        }).toList();
      }
    });
  }

  Future<void> _postCounts() async {
    if (_storeController.text.isEmpty || _rackController.text.isEmpty) {
      _showSnackBar('Please select store and rack first', isError: true);
      return;
    }

    if (_sessionItems.isEmpty) {
      _showSnackBar('No items to post', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await ApiService.postCounts(
        _storeController.text,
        _rackController.text,
      );

      if (result['success'] == true) {
        _showSnackBar(result['message'] ?? 'Counts posted successfully');
        setState(() {
          _sessionItems = [];
          _filteredSessionItems = [];
          _totalQuantity = 0;
        });
      } else {
        _showSnackBar(result['message'] ?? 'Failed to post counts', isError: true);
      }
    } catch (e) {
      _showSnackBar('Error posting counts: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickStoreAndRack() async {
    // Step 1: Fetch stores from uploaded masterfile
    setState(() => _isLoading = true);
    List<dynamic> stores;
    try {
      stores = await ApiService.searchStores('');
      if (stores.isEmpty) {
        _showSnackBar('No stores found. Upload stores via Admin Controls > Masterfile.', isError: true);
        return;
      }
    } catch (e) {
      _showSnackBar('Failed to load stores: $e', isError: true);
      return;
    } finally {
      setState(() => _isLoading = false);
    }

    // Step 2: Show store picker dialog
    final selectedStore = await showDialog<dynamic>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final searchController = TextEditingController();
          List<dynamic> filteredStores = stores;
          
          void filterStores(String query) {
            final lowerQuery = query.toLowerCase();
            filteredStores = stores.where((store) {
              final name = (store['storeName'] ?? '').toString().toLowerCase();
              final code = (store['storeCode'] ?? '').toString().toLowerCase();
              final loc = (store['location'] ?? '').toString().toLowerCase();
              return name.contains(lowerQuery) || code.contains(lowerQuery) || loc.contains(lowerQuery);
            }).toList();
            setDialogState(() {});
          }

          return AlertDialog(
            title: Row(
              children: [
                const Expanded(child: Text('Select Store')),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () => filterStores(searchController.text),
                    ),
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        filteredStores = stores;
                        setDialogState(() {});
                      },
                    ),
                  ],
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                children: [
                  TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: 'Search stores...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onChanged: (value) {},
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filteredStores.length,
                      itemBuilder: (context, index) {
                        final store = filteredStores[index];
                        return ListTile(
                          leading: const Icon(Icons.store),
                          title: Text(store['storeName'] ?? 'Unknown'),
                          subtitle: Text('Code: ${store['storeCode'] ?? 'N/A'} | Racks: ${store['rackCount'] ?? 0}'),
                          onTap: () => Navigator.pop(context, store),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (selectedStore == null) return;

    final storeCode = selectedStore['storeCode']?.toString() ?? '';
    final storeName = selectedStore['storeName']?.toString() ?? '';
    final rackCount = int.tryParse(selectedStore['rackCount']?.toString() ?? '0') ?? 0;

    if (storeCode.isEmpty || rackCount <= 0) {
      _showSnackBar('Invalid store data. Check masterfile upload.', isError: true);
      return;
    }

    // Step 3: Navigate to SelectRackPage with real store data
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectRackPage(
          storeCode: storeCode,
          storeName: storeName,
          rackCount: rackCount,
        ),
      ),
    );

    if (result != null && result is Map<String, dynamic>) {
      setState(() {
        _selectedStoreCode = result['storeCode'] ?? '';
        _selectedStoreName = result['storeName'] ?? '';
        _selectedStoreRackCount = rackCount;
        _storeController.text = _selectedStoreCode;
        _rackController.text = result['rack'] ?? '';
      });
      _loadSessionItems();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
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
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.white, size: 30),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
            title: const Text(
              "Count Information",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
      drawer: _buildSideNav(context),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Branding Banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4A5A70),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.black, width: 1.5),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(2, 4))],
                  ),
                  child: Image.asset(
                    'assets/denim logo.jpg',
                    fit: BoxFit.contain,
                    height: 150,
                    errorBuilder: (context, error, stackTrace) {
                      return const Text(
                        "DenimHub\nRRJ | Bobson | Lee | Petrol",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 45),
                const Text("Criterion", style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Colors.black)),
                const SizedBox(height: 25),

                // Store & Rack Selection Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_selectedStoreName.isNotEmpty) ...[
                        Text(
                          _selectedStoreName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          "Store Code: $_selectedStoreCode",
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        if (_rackController.text.isNotEmpty)
                          Text(
                            "Rack: ${_rackController.text}",
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2D5A5A)),
                          ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: _buildCustomInput(Icons.store, "Store Code", _storeController),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildCustomInput(Icons.inventory, "Rack", _rackController),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2D5A5A),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: _pickStoreAndRack,
                          icon: const Icon(Icons.storefront, color: Colors.white),
                          label: const Text(
                            "Choose Store & Rack",
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Session Summary with Search
                if (_sessionItems.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Current Session',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Text(
                                '$_totalQuantity items',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Search bar for session items
                        Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search session items...',
                              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                              prefixIcon: const Icon(Icons.search, size: 18),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            ),
                            onChanged: _filterSessionItems,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _filteredSessionItems.length > 5 ? 5 : _filteredSessionItems.length,
                          itemBuilder: (context, index) {
                            final item = _filteredSessionItems[index];
                            return ListTile(
                              dense: true,
                              title: Text(item['itemName'] ?? 'Unknown', style: const TextStyle(fontSize: 14)),
                              subtitle: Text(item['itemCode'] ?? '', style: const TextStyle(fontSize: 12)),
                              trailing: Text(
                                'Qty: ${item['quantityCounted']}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            );
                          },
                        ),
                        if (_filteredSessionItems.length > 5)
                          Center(
                            child: TextButton(
                              onPressed: () => _showAllItemsDialog(),
                              child: Text('+ ${_filteredSessionItems.length - 5} more items'),
                            ),
                          ),
                      ],
                    ),
                  ),

                const SizedBox(height: 30),
                _buildGlassyActionBtn(
                  "START COUNT",
                  onTap: () {
                    if (_storeController.text.isNotEmpty && _rackController.text.isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BarcodeScannerPage(
                            storeCode: _storeController.text,
                            rack: _rackController.text,
                          ),
                        ),
                      ).then((_) => _loadSessionItems());
                    } else {
                      _showSnackBar('Please select store and rack first', isError: true);
                    }
                  },
                ),

                const SizedBox(height: 15),

                // Post Counts Button
                _buildSolidActionBtn(
                  "POST COUNTS",
                  const Color.fromARGB(255, 33, 150, 243),
                  onTap: _postCounts,
                ),

                const SizedBox(height: 15),

                _buildSolidActionBtn(
                  "USE BARCODE SCANNER",
                  const Color.fromARGB(255, 255, 17, 0),
                  onTap: () {
                    if (_storeController.text.isNotEmpty && _rackController.text.isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BarcodeScannerPage(
                            storeCode: _storeController.text,
                            rack: _rackController.text,
                          ),
                        ),
                      ).then((_) => _loadSessionItems());
                    } else {
                      _showSnackBar('Please select store and rack first', isError: true);
                    }
                  },
                ),
              ],
            ),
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

  void _showAllItemsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Session Items'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _filteredSessionItems.length,
            itemBuilder: (context, index) {
              final item = _filteredSessionItems[index];
              return ListTile(
                title: Text(item['itemName'] ?? 'Unknown'),
                subtitle: Text('Code: ${item['itemCode']}'),
                trailing: Text('Qty: ${item['quantityCounted']}', style: const TextStyle(fontWeight: FontWeight.bold)),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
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
            const SizedBox(height: 60),

            _drawerItem(Icons.store, "Store", onTap: () {
              setState(() {
                _isStoreMenuOpen = !_isStoreMenuOpen;
              });
            }),

            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              height: _isStoreMenuOpen ? 60 : 0,
              width: double.infinity,
              padding: const EdgeInsets.only(left: 60),
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Row(
                  children: [
                    _buildStatusButton("ACTIVE", Colors.green, () {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const StoreListPage(status: "ACTIVE", themeColor: Colors.green)));
                    }),
                    const SizedBox(width: 10),
                    _buildStatusButton("CLOSED", Colors.red, () {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const StoreListPage(status: "CLOSED", themeColor: Colors.red)));
                    }),
                  ],
                ),
              ),
            ),
            _drawerItem(Icons.smartphone, "Mobile Users", onTap: () {
              Navigator.pop(context);
              Navigator.pop(context, "scroll_to_users");
            }),
            _drawerItem(Icons.inventory, "Find Item", onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const FindItemPage()));
            }),
            _drawerItem(Icons.assignment, "Count", onTap: () => Navigator.pop(context)),
_drawerItem(Icons.bar_chart, "View Results", onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(
                builder: (context) => ViewResultsPage(
                  area: _storeController.text,
                  rackNo: _rackController.text,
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

  Widget _buildCustomInput(IconData icon, String hintText, TextEditingController controller) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.black)),
      child: TextField(
        controller: controller,
        readOnly: true,
        decoration: InputDecoration(icon: Icon(icon), hintText: hintText, border: InputBorder.none),
      ),
    );
  }

  Widget _buildGlassyActionBtn(String label, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(colors: [Color.fromARGB(255, 71, 71, 71), Color.fromARGB(255, 34, 34, 34), Color.fromARGB(255, 71, 71, 71)]),
        ),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSolidActionBtn(String label, Color color, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildStatusButton(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

