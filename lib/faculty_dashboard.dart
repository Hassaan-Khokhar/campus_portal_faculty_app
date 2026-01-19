import 'package:campus_portal_faculty/faculty_login_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'providers/faculty_dashboard_provider.dart'; // Import the new provider
import 'faculty_notice_board.dart';
import 'faculty_lost_found_page.dart'; 
import 'general_notices_page.dart'; 
import 'faculty_timetable_page.dart';
import 'services/notification_service.dart'; 

class FacultyDashboard extends StatefulWidget {
  const FacultyDashboard({super.key});

  @override
  State<FacultyDashboard> createState() => _FacultyDashboardState();
}

class _FacultyDashboardState extends State<FacultyDashboard> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Faculty Theme: Teal
  final Color _facultyColor = const Color(0xFF00897B);
  final Color _secondaryColor = const Color(0xFF00695C);

  final NotificationService _notificationService = NotificationService(); // Create instance

  @override
  // inside _FacultyDashboardState

@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Load Data
    Provider.of<FacultyDashboardProvider>(context, listen: false).loadFacultyData();
    
    // --- THIS IS THE FIX ---
    // Make sure isFaculty is set to TRUE
    _notificationService.listenForNotices(context, isFaculty: true); 
  });
}

  @override
  void dispose() {
    _notificationService.stopListening(); // CLEANUP
    super.dispose();
  }

  void _handleLogout(BuildContext context) async {
    final provider = Provider.of<FacultyDashboardProvider>(context, listen: false);
    await provider.signOut(context);
    
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const FacultyLoginPage()),
        (route) => false,
      );
    }
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("This feature is coming soon!"),
        backgroundColor: _facultyColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Access Provider Data
    final provider = Provider.of<FacultyDashboardProvider>(context);
    
    // Show loading if data isn't ready
    if (provider.isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5F7FA),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF00897B))),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: _buildMinimalAppBar(),
      drawer: _buildSideDrawer(context, provider), // Pass provider to drawer
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            bool isWideScreen = constraints.maxWidth > 600;
            double cardAspectRatio = isWideScreen ? 1.0 : 0.9;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // 1. ID Card with Real Data
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: _buildFacultyIDCard(provider),
                      ),
                    ),

                    // 2. Section Title
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: Text(
                          "Daily Overview",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                      ),
                    ),

                    // 3. Stats Row
                    SliverToBoxAdapter(
                      child: Container(
                        height: 120,
                        margin: const EdgeInsets.only(top: 15, bottom: 30),
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          physics: const BouncingScrollPhysics(),
                          children: [
                            _buildStatCard("Classes\nToday", "3", Icons.class_, Colors.orange),
                            _buildStatCard("Office\nHours", "2:00 PM", Icons.access_time, Colors.blue),
                            _buildStatCard("Pending\nTasks", "5", Icons.task, Colors.redAccent),
                            _buildStatCard("Active\nNotices", "8", Icons.notifications, Colors.teal),
                          ],
                        ),
                      ),
                    ),

                    // 4. Actions Title
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: Text(
                          "Academic Services",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                      ),
                    ),

                    // 5. Action Grid
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverGrid.count(
                        crossAxisCount: isWideScreen ? 4 : 2,
                        crossAxisSpacing: 15,
                        mainAxisSpacing: 15,
                        childAspectRatio: cardAspectRatio,
                        children: [
                          _buildActionCard(
                            title: "General Notices",
                            subtitle: "Student Announcements",
                            icon: Icons.campaign_outlined,
                            color: Colors.blue,
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GeneralNoticesPage())),
                          ),
                          _buildActionCard(
                            title: "Faculty Notices",
                            subtitle: "Staff Only Updates",
                            icon: Icons.folder_shared_outlined,
                            color: Colors.purple,
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyNoticesPage())),
                          ),
                          _buildActionCard(
                            title: "My Timetable",
                            subtitle: "Manage Schedule",
                            icon: Icons.calendar_month_outlined,
                            color: Colors.teal,
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyTimetablePage())),
                          ),
                          _buildActionCard(
                            title: "Lost & Found",
                            subtitle: "View & Report Items",
                            icon: Icons.find_in_page_outlined,
                            color: Colors.orange, 
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyLostFoundPage())),
                          ),
                        ],
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- 1. App Bar ---
  PreferredSizeWidget _buildMinimalAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFFF5F7FA),
      elevation: 0,
      centerTitle: true,
      title: const Text(
        "Faculty Dashboard",
        style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
      ),
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded, color: Colors.black87, size: 28),
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 28),
          tooltip: "Logout",
          onPressed: () => _handleLogout(context),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  // --- 2. ID Card (Connected) ---
  Widget _buildFacultyIDCard(FacultyDashboardProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_facultyColor, _secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _facultyColor.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
            ),
            child: CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white,
              backgroundImage: provider.pfpUrl != null ? NetworkImage(provider.pfpUrl!) : null,
              child: provider.pfpUrl == null 
                  ? const Icon(Icons.person, size: 35, color: Color(0xFF00897B))
                  : null,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider.name, // Real Name
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  "${provider.designation} • ${provider.dept}", // Real Dept/Designation
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "ID: ${provider.facultyId}", // Real ID
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 3. Side Drawer (Connected) ---
  Widget _buildSideDrawer(BuildContext context, FacultyDashboardProvider provider) {
    return Drawer(
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: _facultyColor),
            accountName: Text(
              provider.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            accountEmail: Text(
              provider.facultyId,
              style: const TextStyle(color: Colors.white70),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              backgroundImage: provider.pfpUrl != null ? NetworkImage(provider.pfpUrl!) : null,
              child: provider.pfpUrl == null ? const Icon(Icons.person, size: 40, color: Color(0xFF00897B)) : null,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard_outlined),
            title: const Text('Dashboard'),
            selected: true,
            selectedColor: _facultyColor,
            onTap: () => Navigator.pop(context),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 16, top: 16, bottom: 8),
            child: Text("Academic", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ExpansionTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text("Notices"),
            childrenPadding: const EdgeInsets.only(left: 60),
            children: [
              ListTile(
                title: const Text("General Notices"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const GeneralNoticesPage()));
                },
              ),
              ListTile(
                title: const Text("Faculty Notices"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyNoticesPage()));
                },
              ),
            ],
          ),
          ListTile(
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('My Timetable'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyTimetablePage()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.find_in_page_outlined),
            title: const Text('Lost & Found'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyLostFoundPage()));
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () {
              _showComingSoon(context);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
            ),
            onTap: () {
              Navigator.pop(context);
              _handleLogout(context);
            },
          ),
        ],
      ),
    );
  }

  // --- Helper Widgets (Stat & Action Cards) ---
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 130, margin: const EdgeInsets.only(right: 15), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Icon(icon, color: color, size: 24), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[800])), Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[500], height: 1.2))])]),
    );
  }

  Widget _buildActionCard({required String title, required String subtitle, required IconData icon, required Color color, required VoidCallback onTap}) {
    return Material(
      color: Colors.white, borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 28)), const SizedBox(height: 12), Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.grey[800])), const SizedBox(height: 4), Text(subtitle, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Colors.grey[500]))]),
        ),
      ),
    );
  }
}