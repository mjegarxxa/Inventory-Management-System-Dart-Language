import 'package:flutter/material.dart';
import 'services/api_service.dart';

class ViewResultsPage extends StatefulWidget {
  final String area;
  final String rackNo;

  const ViewResultsPage({
    super.key,
    required this.area,
    required this.rackNo,
  });

  @override
  State<ViewResultsPage> createState() => _ViewResultsPageState();
}

class _ViewResultsPageState extends State<ViewResultsPage> {
  List<dynamic> _results = [];
  List<dynamic> _filteredResults = [];
  List<dynamic> _postedStores = [];
  List<dynamic> _availableStores = [];
  
  String? _selectedStore;
  final TextEditingController _rackController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  
  bool _isLoading = false;
  int _totalQuantity = 0;

  @override
  void initState() {
    super.initState();
    _loadAvailableStores();
    _loadResults();
    _loadPostedStores();
  }

Future<void> _loadPostedStores() async {
    try {
      _postedStores = await ApiService.getPostedStores();
    } catch (e) {
      debugPrint('Load posted stores error: $e');
    }
  }

  Future<void> _loadAvailableStores() async {
    try {
      _availableStores = await ApiService.getStores();
      debugPrint('Loaded ${_availableStores.length} available stores');
    } catch (e) {
      debugPrint('Load available stores error: $e');
    }
  }

  Future<void> _loadResults() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getCountResults(
        storeCode: _selectedStore,
        rack: _rackController.text.trim().isEmpty ? null : _rackController.text.trim(),
      );
      setState(() {
        _results = data ?? [];
        _filteredResults = List.from(_results);
        _totalQuantity = _results.fold(0, (sum, item) => sum + (item['quantityCounted'] as int? ?? 0));
      });
    } catch (e) {
      debugPrint('Load results error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterResults(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredResults = List.from(_results);
      } else {
        final lowerQuery = query.toLowerCase();
        _filteredResults = _results.where((item) {
          final itemName = (item['itemName'] ?? '').toString().toLowerCase();
          final itemCode = (item['itemCode'] ?? '').toString().toLowerCase();
          final barcode = (item['barcode'] ?? '').toString().toLowerCase();
          final storeCode = (item['storeCode'] ?? '').toString().toLowerCase();
          final rack = (item['rack'] ?? '').toString().toLowerCase();
          return itemName.contains(lowerQuery) || 
                 itemCode.contains(lowerQuery) || 
                 barcode.contains(lowerQuery) ||
                 storeCode.contains(lowerQuery) ||
                 rack.contains(lowerQuery);
        }).toList();
      }
    });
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

  Future<void> _postCounts() async {
    if (widget.area.isEmpty || widget.rackNo.isEmpty) {
      _showSnackBar('No active session to post', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await ApiService.postCounts(widget.area, widget.rackNo);
      if (result['success'] == true) {
        _showSnackBar(result['message'] ?? 'Posted successfully');
        _loadResults();
      } else {
        _showSnackBar(result['message'] ?? 'Failed to post', isError: true);
      }
    } catch (e) {
      _showSnackBar('Error: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmDelete(int countId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this record? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await _deleteItem(countId);
    }
  }

  Future<void> _deleteItem(int countId) async {
    setState(() => _isLoading = true);
    try {
      final success = await ApiService.deleteCount(countId);
      if (success) {
        _showSnackBar('Record deleted successfully');
        _loadResults();
      } else {
        _showSnackBar('Failed to delete record', isError: true);
      }
    } catch (e) {
      _showSnackBar('Delete error: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showEditDialog(Map<String, dynamic> item) {
    final qtyController = TextEditingController(text: item['quantityCounted']?.toString() ?? '');
    final rackController = TextEditingController(text: item['rack']?.toString() ?? '');
    final nameController = TextEditingController(text: item['itemName']?.toString() ?? '');
    String? selectedStoreCode = item['storeCode']?.toString();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Record'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Item Name'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: selectedStoreCode,
                  hint: const Text('Select Synced Store'),
                  items: _availableStores.map((store) => DropdownMenuItem<String>(
                    value: store['storeCode']?.toString(),
                    child: Text('${store['storeName'] ?? 'N/A'} (${store['storeCode'] ?? 'N/A'})'),
                  )).toList(),
                  onChanged: (value) => setDialogState(() {
                    selectedStoreCode = value;
                  }),
                  decoration: const InputDecoration(labelText: 'Store/Warehouse'),
                ),
                TextField(
                  controller: rackController,
                  decoration: const InputDecoration(labelText: 'Rack'),
                ),
                TextField(
                  controller: qtyController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final countId = item['countId'];
                final data = <String, dynamic>{
                  'quantityCounted': int.tryParse(qtyController.text) ?? 0,
                  'storeCode': selectedStoreCode ?? '',
                  'rack': rackController.text.trim(),
                  'itemName': nameController.text.trim(),
                };
                Navigator.pop(context);
                setState(() => _isLoading = true);
                try {
                  final result = await ApiService.updateCount(countId, data);
                  setState(() => _isLoading = false);
                  if (result['success'] == true) {
                    _showSnackBar(result['message'] ?? 'Updated successfully');
                    _loadResults();
                  } else {
                    _showSnackBar(result['message'] ?? 'Update failed', isError: true);
                  }
                } catch (e) {
                  setState(() => _isLoading = false);
                  _showSnackBar('Update error: $e', isError: true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                child: Container(
                  height: 45,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by item, code, barcode, store, rack...',
                      hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    ),
                    onChanged: _filterResults,
                  ),
                ),
              ),
              Expanded(
                child: _isLoading && _results.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredResults.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: _loadResults,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 15),
                              itemCount: _filteredResults.length,
                              itemBuilder: (context, index) => _buildItemCard(index),
                            ),
                          ),
              ),
              _buildBottomTotalBar(),
            ],
          ),
          if (_isLoading && _results.isNotEmpty)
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey),
          const SizedBox(height: 20),
          const Text(
            'No Posted Results Yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Text(
            widget.area.isNotEmpty
                ? 'Store: ${widget.area} | Rack: ${widget.rackNo}'
                : 'Select a store and rack to view results',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 30),
          ElevatedButton.icon(
            onPressed: _loadResults,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(65),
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
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text("View Results", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: _loadResults,
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10, top: 10, bottom: 10),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                onPressed: _postCounts,
                child: const Text("POST", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Area:", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  Text("Rack No:", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(widget.area.isNotEmpty ? widget.area : 'All', style: const TextStyle(fontSize: 20)),
                  Text(widget.rackNo.isNotEmpty ? widget.rackNo : 'All', style: const TextStyle(fontSize: 20)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedStore,
                  hint: const Text('All Posted Stores'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Posted Stores')),
                    ..._postedStores.map((store) => DropdownMenuItem(
                      value: store,
                      child: Text(store.toString()),
                    )),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedStore = value;
                    });
                    _loadResults();
                  },
                  decoration: InputDecoration(
                    labelText: 'Filter by Store',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _rackController,
                  decoration: InputDecoration(
                    labelText: 'Filter Rack',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    hintText: 'All Racks',
                  ),
                  onChanged: (value) => _loadResults(),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _loadResults,
                child: const Text('Filter'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
onPressed: () {
                    _selectedStore = null;
                    _rackController.clear();
                    _searchController.clear();
                    _loadResults();
                  },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
                child: const Text('Clear'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(int index) {
    final item = _filteredResults[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5DC),
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(2, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item['itemName'] ?? 'Unknown Item',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'POSTED',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text("Barcode No.: ${item['barcode'] ?? item['itemCode'] ?? 'N/A'}", style: const TextStyle(fontSize: 14)),
          if (item['description'] != null && item['description'].toString().isNotEmpty)
            Text("Description: ${item['description']}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 5),
          Text("Store: ${item['storeCode'] ?? 'N/A'} | Rack: ${item['rack'] ?? 'N/A'}", 
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Text("Quantity: ", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.black),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        "${item['quantityCounted'] ?? 0}",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                    onPressed: () => _showEditDialog(item),
                    tooltip: 'Edit',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    onPressed: () => _confirmDelete(item['countId'] ?? 0),
                    tooltip: 'Delete',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return 'N/A';
    try {
      final date = DateTime.parse(dateValue.toString());
      return '${date.month}/${date.day}/${date.year}';
    } catch (e) {
      return 'N/A';
    }
  }

  Widget _buildBottomTotalBar() {
    final filteredTotal = _filteredResults.fold(0, (sum, item) => sum + (item['quantityCounted'] as int? ?? 0));
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Total:", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              Text("${_filteredResults.length} Items", style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
          Text("$filteredTotal Stocks", style: const TextStyle(color: Colors.white, fontSize: 22)),
        ],
      ),
    );
  }
}

