import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'faculty_report_item_page.dart';
import '../providers/faculty_lost_found_provider.dart';
import 'models/lost_found_model.dart';

class FacultyLostFoundPage extends StatefulWidget {
  const FacultyLostFoundPage({super.key});

  @override
  State<FacultyLostFoundPage> createState() => _FacultyLostFoundPageState();
}

class _FacultyLostFoundPageState extends State<FacultyLostFoundPage> with SingleTickerProviderStateMixin {
  final Color _facultyColor = const Color(0xFF00897B);
  
  // Tabs & Filter
  late TabController _tabController;
  int _selectedFilterIndex = 0; // 0: All, 1: Lost, 2: Found

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Fetch BOTH public and personal data on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<FacultyLostFoundProvider>(context, listen: false);
      provider.fetchItems();
      provider.fetchMyItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text("Lost & Found", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        // --- ADDED TAB BAR ---
        bottom: TabBar(
          controller: _tabController,
          labelColor: _facultyColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: _facultyColor,
          tabs: const [
            Tab(text: "Public Feed"),
            Tab(text: "My Requests"),
          ],
        ),
      ),
      body: Consumer<FacultyLostFoundProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00897B)));
          }

          // Map Data to Models
          final publicModels = _mapToModels(provider.items);
          final myModels = _mapToModels(provider.myItems);

          return Column(
            children: [
              // Filter Toggle (Visible on Public Feed mostly, but works for both)
              if (_tabController.index == 0 || true) _buildFilterSection(),

              // --- TAB VIEW ---
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Public Feed
                    _buildListContent(publicModels, false),
                    // My Requests (Pass provider for deletion)
                    _buildListContent(myModels, true, provider),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FacultyReportItemPage()),
          );
        },
        backgroundColor: _facultyColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Report Item", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // --- Build List Content ---
  Widget _buildListContent(List<LostFoundItem> items, bool isMine, [FacultyLostFoundProvider? provider]) {
    // Filter Logic
    List<LostFoundItem> displayedItems = items;
    if (_selectedFilterIndex == 1) {
      displayedItems = items.where((i) => i.status == ItemStatus.lost).toList();
    } else if (_selectedFilterIndex == 2) {
      displayedItems = items.where((i) => i.status == ItemStatus.found).toList();
    }

    if (displayedItems.isEmpty) return _buildEmptyState();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: displayedItems.length,
          itemBuilder: (context, index) {
            return _buildItemCard(displayedItems[index], isMine, provider);
          },
        ),
      ),
    );
  }

  // --- Helper: Map DB JSON to Model ---
  List<LostFoundItem> _mapToModels(List<Map<String, dynamic>> rawData) {
    return rawData.map((data) {
      return LostFoundItem(
        id: data['id'].toString(), // Ensure ID is captured
        title: data['title'] ?? 'Unknown Item',
        description: data['description'] ?? '',
        location: data['location'] ?? '',
        contactName: data['contact_name'] ?? '',
        contactNumber: data['contact_number'] ?? '',
        date: DateTime.tryParse(data['date_reported']) ?? DateTime.now(),
        status: data['type'] == 'lost' ? ItemStatus.lost : ItemStatus.found,
        imageUrls: List<String>.from(data['image_urls'] ?? []),
        approvalStatus: data['status'] ?? 'pending',
      );
    }).toList();
  }

  // --- Filter UI ---
  Widget _buildFilterSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildFilterChip("All", 0),
          const SizedBox(width: 12),
          _buildFilterChip("Lost", 1),
          const SizedBox(width: 12),
          _buildFilterChip("Found", 2),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int index) {
    bool isSelected = _selectedFilterIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilterIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _facultyColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? _facultyColor : Colors.grey[300]!),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[700],
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // --- Card UI ---
  Widget _buildItemCard(LostFoundItem item, bool isMine, [FacultyLostFoundProvider? provider]) {
    bool isLost = item.status == ItemStatus.lost;
    Color statusColor = isLost ? Colors.redAccent : _facultyColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- MY REQUESTS HEADER (Mimicked from Student App) ---
          if (isMine)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: item.approvalStatus == 'approved' ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item.approvalStatus.toUpperCase(),
                      style: TextStyle(
                        color: item.approvalStatus == 'approved' ? Colors.green : Colors.orange,
                        fontSize: 10, fontWeight: FontWeight.bold
                      ),
                    ),
                  ),
                  // DELETE BUTTON
                  GestureDetector(
                    onTap: () => _confirmDelete(provider, item.id),
                    child: const Row(
                      children: [
                        Icon(Icons.delete_outline, size: 18, color: Colors.red),
                        SizedBox(width: 4),
                        Text("Delete", style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Header: Date & Status
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Icon(Icons.calendar_today, size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 6),
                  Text("${item.date.day}/${item.date.month}/${item.date.year}", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                ]),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Text(isLost ? "LOST" : "FOUND", style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ],
            ),
          ),

          // Images
          SizedBox(
            height: 150,
            child: item.imageUrls.isEmpty
                ? Center(child: Icon(Icons.image_not_supported_outlined, color: Colors.grey[300], size: 50))
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: item.imageUrls.length,
                    itemBuilder: (context, index) {
                      return Container(
                        width: 200,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                            image: NetworkImage(item.imageUrls[index]),
                            fit: BoxFit.contain,
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.location_on, size: 18, color: statusColor),
                  const SizedBox(width: 4),
                  Expanded(child: Text(item.location, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500))),
                ]),
                const SizedBox(height: 12),
                Text(item.description, style: TextStyle(color: Colors.grey[700], height: 1.4)),
                const SizedBox(height: 20),
                
                // Contact
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade200)),
                  child: Row(children: [
                    CircleAvatar(backgroundColor: statusColor.withOpacity(0.1), radius: 20, child: Icon(Icons.phone, size: 20, color: statusColor)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(isLost ? "If found, please call:" : "Reported by:", style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                        const SizedBox(height: 2),
                        Text(item.contactName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(item.contactNumber, style: TextStyle(color: statusColor, fontWeight: FontWeight.w600, fontSize: 14)),
                      ]),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(FacultyLostFoundProvider? provider, String itemId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Request?"),
        content: const Text("Are you sure you want to delete this item? This cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              provider?.deleteItem(itemId);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.search_off_rounded, size: 80, color: Colors.grey[300]), const SizedBox(height: 10), Text("No items found", style: TextStyle(color: Colors.grey[500], fontSize: 16))]),
    );
  }
}
