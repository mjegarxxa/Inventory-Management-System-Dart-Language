import 'package:flutter/material.dart';
import 'count_information_page.dart';
import 'main.dart';
import 'store_list_page.dart';
import 'find_item_page.dart';
import 'admin_controls_page.dart';
import 'view_results_page.dart';
import 'manage_account_page.dart';
import 'services/api_service.dart';
import '../services/auth_service.dart';


class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _isStoreMenuOpen = false;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _usersKey = GlobalKey();
  final TextEditingController areaController = TextEditingController(text: " ");
  final TextEditingController rackNoController = TextEditingController(text: " ");
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isSearching = false;
  String _searchType = '';

  // Dynamic data from database
  int _activeStoreCount = 0;
  int _closedStoreCount = 0;
  List<dynamic> _users = [];
  bool _isLoadingDashboard = false;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  void dispose() {
    areaController.dispose();
    rackNoController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoadingDashboard = true);
    try {
      final storeCounts = await ApiService.getStoreCounts();
      if (storeCounts != null) {
        _activeStoreCount = storeCounts['active'] ?? 0;
        _closedStoreCount = storeCounts['closed'] ?? 0;
      }
      final users = await ApiService.getUsers();
      _users = users;
    } catch (e) {
      print('Dashboard data error: $e');
    } finally {
      setState(() => _isLoadingDashboard = false);
    }
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }
    setState(() => _isSearching = true);
    try {
      final items = await ApiService.searchItems(query);
      if (items.isNotEmpty) {
        setState(() {
          _searchResults = items;
          _searchType = 'items';
          _isSearching = false;
        });
        return;
      }
      final stores = await ApiService.searchStores(query);
      if (stores.isNotEmpty) {
        setState(() {
          _searchResults = stores;
          _searchType = 'stores';
          _isSearching = false;
        });
        return;
      }
      setState(() {
        _searchResults = [];
        _searchType = '';
        _isSearching = false;
      });
    } catch (e) {
      print('Search error: $e');
      setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      drawer: _buildSideNav(context),
      body: Column(
        children: [
          _buildTopBar(context),
          if (_isSearching)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: CircularProgressIndicator(),
            )
          else if (_searchResults.isNotEmpty)
            Expanded(child: _buildSearchResults())
          else
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("DASHBOARD",
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 15),
                    _buildSectionContainer(
                      title: "STORES",
                      child: Row(
                        children: [
                          _buildStatusCard("ACTIVE", _activeStoreCount.toString(), Colors.green, () {
                            Navigator.push(context, MaterialPageRoute(
                              builder: (context) => const StoreListPage(status: "ACTIVE", themeColor: Colors.green),
                            ));
                          }),
                          const SizedBox(width: 15),
                          _buildStatusCard("CLOSED", _closedStoreCount.toString(), Colors.red, () {
                            Navigator.push(context, MaterialPageRoute(
                              builder: (context) => const StoreListPage(status: "CLOSED", themeColor: Colors.red),
                            ));
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      key: _usersKey,
                      child: _buildSectionContainer(
                        title: "USERS",
                        child: _isLoadingDashboard
                            ? const Center(child: Padding(
                                padding: EdgeInsets.all(20.0),
                                child: CircularProgressIndicator(),
                              ))
                            : _users.isEmpty
                                ? const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(20.0),
                                      child: Text('No users found.',
                                          style: TextStyle(color: Colors.grey, fontSize: 16)),
                                    ),
                                  )
                                : Column(
                                    children: _users.map((user) => _buildUserTile(user)).toList(),
                                  ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    return Container(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Search Results (${_searchResults.length})',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(
                onPressed: () => setState(() {
                  _searchResults = [];
                  _searchController.clear();
                }),
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: _searchResults.length,
              itemBuilder: (context, index) {
                if (_searchType == 'items') {
                  return _buildItemSearchResult(_searchResults[index]);
                } else {
                  return _buildStoreSearchResult(_searchResults[index]);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemSearchResult(dynamic item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF2D5A5A),
          child: Icon(Icons.checkroom, color: Colors.white),
        ),
        title: Text(item['itemName'] ?? 'Unknown Item'),
        subtitle: Text('Code: ${item['itemCode'] ?? 'N/A'} | Class: ${item['itemClass'] ?? 'N/A'}'),
        trailing: Text('₱${item['price'] ?? 0}'),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FindItemPage())),
      ),
    );
  }

  Widget _buildStoreSearchResult(dynamic store) {
    final isActive = store['isActive'] ?? true;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isActive ? Colors.green : Colors.red,
          child: const Icon(Icons.store, color: Colors.white),
        ),
        title: Text(store['storeName'] ?? 'Unknown Store'),
        subtitle: Text('Code: ${store['storeCode'] ?? 'N/A'} | ${store['location'] ?? ''}'),
        trailing: Text('Racks: ${store['rackCount'] ?? 0}'),
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (context) => StoreListPage(
            status: isActive ? "ACTIVE" : "CLOSED",
            themeColor: isActive ? Colors.green : Colors.red,
          ),
        )),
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
          Builder(
            builder: (innerContext) => IconButton(
              icon: const Icon(Icons.menu, color: Colors.white, size: 30),
              onPressed: () => Scaffold.of(innerContext).openDrawer(),
            ),
          ),
          const SizedBox(width: 5),
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white54, width: 1),
            ),
            child: CircleAvatar(
              backgroundColor: Colors.transparent,
              radius: 20,
              child: ClipOval(
                child: Image.asset(
                  'assets/denimhub logo.jpg',
                  fit: BoxFit.cover,
                  width: 40,
                  height: 40,
                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, color: Colors.white),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 35,
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  fillColor: Colors.white24,
                  filled: true,
                  hintText: "Search items, stores...",
                  hintStyle: const TextStyle(color: Colors.white70, fontSize: 12),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search, color: Colors.white, size: 20),
                    onPressed: () => _performSearch(_searchController.text.trim()),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: BorderSide.none),
                ),
                onSubmitted: _performSearch,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _buildProfileMenu(context),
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
              Future.delayed(const Duration(milliseconds: 100), () {
                if (_usersKey.currentContext != null) {
                  Scrollable.ensureVisible(
                    _usersKey.currentContext!,
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeInOut,
                  );
                }
              });
            }),
            _drawerItem(Icons.inventory, "Find Item", onTap: () async {
              Navigator.pop(context);
              final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => const FindItemPage()));
              if (result == "scroll_to_users") {
                _scrollController.animateTo(
                  _scrollController.position.maxScrollExtent,
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOut,
                );
              }
            }),
            _drawerItem(Icons.assignment, "Count", onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const CountInformationPage()));
            }),
_drawerItem(Icons.bar_chart, "View Results", onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(
                builder: (context) => ViewResultsPage(
                  area: areaController.text.trim(),
                  rackNo: rackNoController.text.trim(),
                ),
              ));
            }),
            _drawerItem(Icons.settings, "Admin Controls", onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminControlsPage()));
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
                  errorBuilder: (context, error, stackTrace) => const Text(
                    "DenimHub",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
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
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 4, offset: const Offset(0, 2))],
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
        child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildProfileMenu(BuildContext context) {
    return PopupMenuButton<int>(
      offset: const Offset(0, 50),
      color: const Color(0xFF1A1A1A),
      icon: const CircleAvatar(
        backgroundColor: Colors.blueAccent,
        child: Icon(Icons.person, color: Colors.white),
      ),
      onSelected: (value) async {
        switch (value) {
          case 1:
            Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageAccountPage()));
            break;
          case 2:
            final confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Confirm Logout'),
                content: const Text('This will clear your session and record logout time.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            );
            if (confirm == true) {
              try {
                await ApiService.logout();
              } catch (e) {
                debugPrint('Logout API error: $e');
              }
              await AuthService.clearAuthData();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                  (route) => false,
                );
              }
            }
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.settings, color: Colors.black),
                SizedBox(width: 15),
                Text("Manage Account", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        PopupMenuItem(
          value: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.logout, color: Colors.white),
                SizedBox(width: 10),
                Text("Logout", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionContainer({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _buildStatusCard(String label, String count, Color countColor, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F5DC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade400),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(2, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(count,
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: countColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserTile(dynamic user) {
    final username = user['username']?.toString() ?? 'Unknown User';
    final storeCode = user['storeCode']?.toString() ?? '';
    final lastLogin = user['lastLogin']?.toString() ?? '';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFDFD),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.orangeAccent,
            child: Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(username, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (storeCode.isNotEmpty)
                  Text('Store: $storeCode', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          if (lastLogin.isNotEmpty)
            Text(
              _formatDateShort(lastLogin),
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
        ],
      ),
    );
  }

  String _formatDateShort(String dateValue) {
    try {
      final date = DateTime.parse(dateValue);
      return '${date.month}/${date.day}/${date.year}';
    } catch (e) {
      return '';
    }
  }
}
