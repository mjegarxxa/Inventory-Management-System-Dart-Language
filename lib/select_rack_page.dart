import 'package:flutter/material.dart';

class SelectRackPage extends StatefulWidget {
  final String storeCode;
  final String storeName;
  final int rackCount;

  const SelectRackPage({
    super.key,
    required this.storeCode,
    required this.storeName,
    required this.rackCount,
  });

  @override
  State<SelectRackPage> createState() => _SelectRackPageState();
}

class _SelectRackPageState extends State<SelectRackPage> {
  int? selectedRack;
  final TextEditingController _searchController = TextEditingController();
  List<int> _racks = [];
  List<int> _filteredRacks = [];

  @override
  void initState() {
    super.initState();
    // Dynamically generate racks based on store's rackCount from masterfile
    _racks = List.generate(widget.rackCount, (index) => index + 1);
    _filteredRacks = List.from(_racks);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _searchRacks(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredRacks = List.from(_racks);
      } else {
        _filteredRacks = _racks.where((rack) {
          return rack.toString().contains(query);
        }).toList();
      }
    });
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
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.reply, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Racks - ${widget.storeName}",
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    side: const BorderSide(color: Colors.white38),
                  ),
                  onPressed: selectedRack != null ? () {
                    Navigator.pop(context, {
                      'storeCode': widget.storeCode,
                      'storeName': widget.storeName,
                      'rack': selectedRack.toString(),
                    });
                  } : null,
                  child: const Text("Select", style: TextStyle(color: Colors.white)),
                ),
              )
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          // Store Info Header
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(15),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF4A5A70),
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.storeName,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  "Store Code: ${widget.storeCode}",
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                Text(
                  "Available Racks: ${widget.rackCount}",
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15.0),
            child: Container(
              height: 45,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black),
              ),
              child: TextField(
                controller: _searchController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'Search rack number...',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () => _searchRacks(_searchController.text.trim()),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
                onChanged: _searchRacks,
              ),
            ),
          ),

          const Padding(
            padding: EdgeInsets.only(left: 15, top: 10, bottom: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text("Select a Rack", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
          ),

          Expanded(
            child: _filteredRacks.isEmpty
                ? const Center(
                    child: Text(
                      'No racks found.',
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.2,
                    ),
                    itemCount: _filteredRacks.length,
                    itemBuilder: (context, index) {
                      final rack = _filteredRacks[index];
                      final isSelected = selectedRack == rack;
                      return GestureDetector(
                        onTap: () => setState(() => selectedRack = rack),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF2D5A5A) : const Color(0xFFE6E2D3),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected ? Colors.deepPurpleAccent : Colors.black45,
                              width: isSelected ? 2.5 : 1,
                            ),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 4))
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.inventory_2,
                                size: 30,
                                color: isSelected ? Colors.white : Colors.black54,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Rack $rack",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? Colors.white : Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

