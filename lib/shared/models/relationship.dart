import '../enums/relationship_status.dart';
import '../enums/relationship_type.dart';
import 'relationship_member.dart';

class Relationship {
  const Relationship({
    required this.id,
    required this.type,
    required this.status,
    required this.inviteCode,
    required this.startDate,
    required this.createdBy,
    required this.members,
  });

  final String id;
  final RelationshipType type;
  final RelationshipStatus status;
  final String inviteCode;
  final DateTime startDate;
  final String createdBy;
  final List<RelationshipMember> members;

  int get relationshipDays => DateTime.now().difference(startDate).inDays + 1;
}
