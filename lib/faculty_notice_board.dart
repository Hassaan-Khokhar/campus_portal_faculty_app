import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/notice_model.dart';
import 'providers/notice_provider.dart'; // Import the provider

class FacultyNoticesPage extends StatefulWidget {
  const FacultyNoticesPage({super.key});

  @override
  State<FacultyNoticesPage> createState() => _FacultyNoticesPageState();
}

class _FacultyNoticesPageState extends State<FacultyNoticesPage> {
  
  @override
  void initState() {
    super.initState();
    // Fetch Faculty Notices (isFacultyOnly = true) on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<NoticeProvider>(context, listen: false).fetchNotices(fetchFacultyOnly: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    // --- Access Provider Data ---
    final noticeProvider = Provider.of<NoticeProvider>(context);
    final List<Notice> displayedNotices = noticeProvider.notices;
    final bool isLoading = noticeProvider.isLoading;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Faculty Notices",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black87),
            onPressed: () => noticeProvider.fetchNotices(fetchFacultyOnly: true),
          )
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF00897B)))
              : displayedNotices.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: displayedNotices.length,
                      itemBuilder: (context, index) {
                        return AnimatedNoticeCard(notice: displayedNotices[index]);
                      },
                    ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_shared_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            "No faculty notices found",
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }
}

// --- Components (Kept EXACTLY as provided to ensure standalone functionality) ---

class AnimatedNoticeCard extends StatefulWidget {
  final Notice notice;
  const AnimatedNoticeCard({super.key, required this.notice});

  @override
  State<AnimatedNoticeCard> createState() => _AnimatedNoticeCardState();
}

class _AnimatedNoticeCardState extends State<AnimatedNoticeCard> with SingleTickerProviderStateMixin {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    Color accentColor = const Color(0xFF00897B); // Default Teal
    IconData icon = Icons.assignment;

    // Simplified type logic for Faculty Notices
    if (widget.notice.type == NoticeType.academic) {
      icon = Icons.school;
    } else if (widget.notice.type == NoticeType.alert) {
      accentColor = Colors.redAccent;
      icon = Icons.priority_high;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutQuart,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _isExpanded ? Colors.white : Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _isExpanded ? accentColor.withOpacity(0.3) : Colors.grey.shade100, width: _isExpanded ? 1.5 : 1),
        boxShadow: [
          BoxShadow(color: _isExpanded ? accentColor.withOpacity(0.05) : Colors.grey.withOpacity(0.05), blurRadius: _isExpanded ? 20 : 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: accentColor, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.notice.title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                              const SizedBox(width: 4),
                              Text(
                                _formatDate(widget.notice.datePosted),
                                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                              ),
                              const SizedBox(width: 8),
                              // Always show STAFF badge here as this is the Faculty Specific page
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00897B).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  "STAFF ONLY",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF00897B),
                                  ),
                                ),
                              )
                            ],
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOutQuart,
                      child: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey[400]),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.fastOutSlowIn,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: _isExpanded ? null : 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 16),
                        Text(widget.notice.description, style: TextStyle(fontSize: 15, color: Colors.grey[800], height: 1.5)),
                        if (widget.notice.deadline != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.withOpacity(0.2)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined, size: 18, color: Colors.red),
                                const SizedBox(width: 8),
                                Text("Deadline: ${_formatDate(widget.notice.deadline!)}", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600, fontSize: 13)),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }
}