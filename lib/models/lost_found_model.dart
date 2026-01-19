
enum ItemStatus { lost, found }

class LostFoundItem {
  final String id; // Added ID for deletion
  final String title;
  final String description;
  final String location;
  final String contactName;
  final String contactNumber;
  final DateTime date;
  final ItemStatus status;
  final List<String> imageUrls; 
  final String approvalStatus; // Added for My Requests Badge

  LostFoundItem({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.contactName,
    required this.contactNumber,
    required this.date,
    required this.status,
    required this.imageUrls,
    this.approvalStatus = 'approved',
  });
}