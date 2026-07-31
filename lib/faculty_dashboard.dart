import 'package:campus_portal_faculty/faculty_login_page.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'providers/faculty_dashboard_provider.dart'; // Import the new provider
import 'providers/faculty_timetable_provider.dart';
import 'providers/notice_provider.dart';
import 'models/slot_model.dart';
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
  final ImagePicker _picker = ImagePicker();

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
    
    // Load Timetable for dashboard stats
    Provider.of<FacultyTimetableProvider>(context, listen: false).loadSchedule();

    // Load Faculty Notices count for dashboard stats
    Provider.of<NoticeProvider>(context, listen: false).fetchNotices(fetchFacultyOnly: true);
    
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

  // --- PROFILE PHOTO METHODS ---

  Future<void> _pickAndUpload(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image != null && mounted) {
      CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: image.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressQuality: 70,
        maxWidth: 512,
        maxHeight: 512,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Adjust Profile Photo',
            toolbarColor: Colors.white,
            toolbarWidgetColor: Colors.black87,
            backgroundColor: const Color(0xFFF5F7FA),
            activeControlsWidgetColor: const Color(0xFF00897B),
            cropFrameColor: const Color(0xFF00897B),
            cropGridColor: Colors.transparent,
            cropFrameStrokeWidth: 4,
            dimmedLayerColor: Colors.black.withOpacity(0.7),
            statusBarLight: true,
            navBarLight: true,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
            hideBottomControls: false,
            cropStyle: CropStyle.circle,
          ),
          IOSUiSettings(
            title: 'Adjust Profile Photo',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            doneButtonTitle: 'Done',
            cancelButtonTitle: 'Cancel',
            cropStyle: CropStyle.circle,
          ),
          WebUiSettings(
            context: context,
            presentStyle: WebPresentStyle.dialog,
          ),
        ],
      );

      if (croppedFile != null && mounted) {
        await Provider.of<FacultyDashboardProvider>(context, listen: false)
            .uploadProfilePicture(XFile(croppedFile.path), context);
      }
    }
  }

  void _showPhotoSourceSheet(BuildContext context) {
    final bool isLaptop = MediaQuery.of(context).size.width > 600;
    if (isLaptop) {
      _pickAndUpload(ImageSource.gallery);
    } else {
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 16),
                const Text("Choose Source", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.photo_library, color: Colors.blue)),
                  title: const Text('Gallery'),
                  onTap: () { Navigator.pop(ctx); _pickAndUpload(ImageSource.gallery); },
                ),
                ListTile(
                  leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.camera_alt, color: Colors.green)),
                  title: const Text('Camera'),
                  onTap: () { Navigator.pop(ctx); _pickAndUpload(ImageSource.camera); },
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  void _confirmDeletePhoto(BuildContext parentContext) {
    showDialog(
      context: parentContext,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Remove Photo"),
        content: const Text("Are you sure you want to remove your profile photo?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("Cancel", style: TextStyle(color: Colors.grey[600]))),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (Navigator.canPop(parentContext)) Navigator.pop(parentContext);
              Provider.of<FacultyDashboardProvider>(parentContext, listen: false).deleteProfilePicture(parentContext);
            },
            child: const Text("Remove", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showProfileOptionsSheet(BuildContext context, String? currentPfpUrl) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _facultyColor, width: 2)),
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: currentPfpUrl != null ? NetworkImage(currentPfpUrl) : null,
                  child: currentPfpUrl == null ? Icon(Icons.person, size: 50, color: _facultyColor) : null,
                ),
              ),
              const SizedBox(height: 20),
              const Text("Profile Photo", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.edit, color: Colors.blue)),
                title: const Text("Update Profile Photo"),
                onTap: () { Navigator.pop(sheetCtx); _showPhotoSourceSheet(context); },
              ),
              if (currentPfpUrl != null)
                ListTile(
                  leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.delete, color: Colors.red)),
                  title: const Text("Delete Profile Photo"),
                  onTap: () => _confirmDeletePhoto(context),
                ),
            ],
          ),
        );
      },
    );
  }

  // Refresh daily overview stats (timetable + notices)
  void _refreshStats() {
    Provider.of<FacultyTimetableProvider>(context, listen: false).loadSchedule();
    Provider.of<NoticeProvider>(context, listen: false).fetchNotices(fetchFacultyOnly: true);
  }

  // Navigate to a page and refresh stats when returning
  void _navigateAndRefresh(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _refreshStats();
  }

  // Helper to get today's day abbreviation (Mon, Tue, etc.)
  String _getTodayAbbreviation() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[DateTime.now().weekday - 1]; // weekday: 1=Mon, 7=Sun
  }

  @override
  Widget build(BuildContext context) {
    // Access Provider Data
    final provider = Provider.of<FacultyDashboardProvider>(context);
    final timetableProvider = Provider.of<FacultyTimetableProvider>(context);
    final noticeProvider = Provider.of<NoticeProvider>(context);

    // Compute today's stats from timetable
    final String today = _getTodayAbbreviation();
    final List<SlotData> todaySlots = timetableProvider.weeklySchedule[today] ?? [];
    final int classCount = todaySlots.where((s) => s.type == SlotType.classSession).length;
    final int activeNoticeCount = noticeProvider.notices.length;

    // Compute Next Class
    final SlotData? nextClass = _getNextClass(todaySlots);
    final String nextClassRoom = nextClass != null ? nextClass.room : "Done";
    final String nextClassName = nextClass != null ? nextClass.title : "No more classes";
    final String nextClassTime = nextClass != null ? "${nextClass.startTime} - ${nextClass.endTime}" : "";

    // Compute Next Office Hour
    final SlotData? nextOffice = _getNextOfficeHour(todaySlots);
    final String officeHourDisplay = nextOffice != null ? nextOffice.startTime : "Done";
    final String officeHourSub = nextOffice != null ? "${nextOffice.startTime} - ${nextOffice.endTime}" : "Day finished";
    final bool hasUpcomingOffice = nextOffice != null;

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
                            _buildStatCard("Classes\nToday", "$classCount", Icons.class_, Colors.orange),
                            _buildNextClassCard(nextClassRoom, nextClassName, nextClassTime, nextClass != null),
                            _buildOfficeHourCard(officeHourDisplay, officeHourSub, hasUpcomingOffice),
                            _buildStatCard("Active\nNotices", "$activeNoticeCount", Icons.notifications, Colors.teal),
                            _buildStatCard("Pending\nTasks", "Soon", Icons.hourglass_top_rounded, Colors.grey),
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
                            onTap: () => _navigateAndRefresh(const GeneralNoticesPage()),
                          ),
                          _buildActionCard(
                            title: "Faculty Notices",
                            subtitle: "Staff Only Updates",
                            icon: Icons.folder_shared_outlined,
                            color: Colors.purple,
                            onTap: () => _navigateAndRefresh(const FacultyNoticesPage()),
                          ),
                          _buildActionCard(
                            title: "My Timetable",
                            subtitle: "Manage Schedule",
                            icon: Icons.calendar_month_outlined,
                            color: Colors.teal,
                            onTap: () => _navigateAndRefresh(const FacultyTimetablePage()),
                          ),
                          _buildActionCard(
                            title: "Lost & Found",
                            subtitle: "View & Report Items",
                            icon: Icons.find_in_page_outlined,
                            color: Colors.orange, 
                            onTap: () => _navigateAndRefresh(const FacultyLostFoundPage()),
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

  // --- 2. ID Card (Connected + Clickable Profile Photo) ---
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
          // --- CLICKABLE PROFILE PICTURE WITH UPLOAD PROGRESS ---
          GestureDetector(
            onTap: provider.isUploading
                ? null
                : () => _showProfileOptionsSheet(context, provider.pfpUrl),
            child: Stack(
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
                // Upload Progress Overlay
                if (provider.isUploading)
                  Positioned.fill(
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withOpacity(0.5),
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: provider.uploadProgress,
                                strokeWidth: 3,
                                backgroundColor: Colors.white.withOpacity(0.3),
                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                              Text(
                                "${(provider.uploadProgress * 100).toInt()}%",
                                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                // Edit badge (hide during upload)
                if (!provider.isUploading)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: _facultyColor, width: 1.5),
                      ),
                      child: Icon(Icons.edit, color: _facultyColor, size: 12),
                    ),
                  ),
              ],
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
                  _navigateAndRefresh(const GeneralNoticesPage());
                },
              ),
              ListTile(
                title: const Text("Faculty Notices"),
                onTap: () {
                  Navigator.pop(context);
                  _navigateAndRefresh(const FacultyNoticesPage());
                },
              ),
            ],
          ),
          ListTile(
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('My Timetable'),
            onTap: () {
              Navigator.pop(context);
              _navigateAndRefresh(const FacultyTimetablePage());
            },
          ),
          ListTile(
            leading: const Icon(Icons.find_in_page_outlined),
            title: const Text('Lost & Found'),
            onTap: () {
              Navigator.pop(context);
              _navigateAndRefresh(const FacultyLostFoundPage());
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

  // --- Helper: Find Next Class ---
  /// Parse "08:30 AM" into a DateTime for today
  DateTime? _parseSlotTime(String timeStr) {
    try {
      timeStr = timeStr.trim().toUpperCase();
      final parts = timeStr.split(' ');
      if (parts.length != 2) return null;
      final tp = parts[0].split(':');
      int hour = int.parse(tp[0]);
      int minute = int.parse(tp[1]);
      if (parts[1] == 'PM' && hour != 12) hour += 12;
      if (parts[1] == 'AM' && hour == 12) hour = 0;
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, hour, minute);
    } catch (_) {
      return null;
    }
  }

  /// Returns the next upcoming class (starts after now), or null if all done
  SlotData? _getNextClass(List<SlotData> todaySlots) {
    final now = DateTime.now();
    for (final slot in todaySlots) {
      if (slot.type != SlotType.classSession) continue;
      final startDt = _parseSlotTime(slot.startTime);
      if (startDt != null && startDt.isAfter(now)) return slot;
    }
  }

  /// Returns the next upcoming office hour (starts after now), or null if all done
  SlotData? _getNextOfficeHour(List<SlotData> todaySlots) {
    final now = DateTime.now();
    for (final slot in todaySlots) {
      if (slot.type != SlotType.officeHour) continue;
      final startDt = _parseSlotTime(slot.startTime);
      if (startDt != null && startDt.isAfter(now)) return slot;
    }
    return null;
  }

  // --- Next Class Card (special design) ---
  Widget _buildNextClassCard(String room, String courseName, String timeRange, bool hasNext) {
    return Container(
      width: 145,
      margin: const EdgeInsets.only(right: 15),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasNext ? _facultyColor.withOpacity(0.08) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: hasNext ? Border.all(color: _facultyColor.withOpacity(0.3), width: 1) : null,
        boxShadow: [
          BoxShadow(
            color: hasNext ? _facultyColor.withOpacity(0.1) : Colors.grey.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    hasNext ? Icons.navigate_next_rounded : Icons.check_circle_outline,
                    color: hasNext ? _facultyColor : Colors.grey,
                    size: 18,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    "Next Class",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: hasNext ? _facultyColor : Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (hasNext && timeRange.isNotEmpty)
            Text(
              timeRange,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: _facultyColor.withOpacity(0.7),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                room,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: hasNext ? _facultyColor : Colors.grey[600],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                courseName,
                style: TextStyle(fontSize: 10, color: Colors.grey[500], height: 1.2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
  Widget _buildOfficeHourCard(String title, String subtitle, bool hasNext) {
    Color cardColor = Colors.blue;
    return Container(
      width: 145,
      margin: const EdgeInsets.only(right: 15),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasNext ? cardColor.withOpacity(0.08) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: hasNext ? Border.all(color: cardColor.withOpacity(0.3), width: 1) : null,
        boxShadow: [
          BoxShadow(
            color: hasNext ? cardColor.withOpacity(0.1) : Colors.grey.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    hasNext ? Icons.access_time : Icons.check_circle_outline,
                    color: hasNext ? cardColor : Colors.grey,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "Office Hour",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: hasNext ? cardColor : Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: hasNext ? cardColor : Colors.grey[600],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 10, color: Colors.grey[500], height: 1.2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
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