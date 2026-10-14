class UploadedBomFileModel {
  final String id;
  final String projectId;
  final String project;
  final String uploadDate;
  final int items;
  final String status; // 'Pending', 'Shared to Shippers', 'Locked'
  final String buildingName;
  final String customer;
  final String jobId;
  bool isSelected;

  UploadedBomFileModel({
    required this.id,
    required this.projectId,
    required this.project,
    required this.uploadDate,
    required this.items,
    required this.status,
    this.buildingName = '',
    this.customer = '',
    this.jobId = '',
    this.isSelected = false,
  });
}
