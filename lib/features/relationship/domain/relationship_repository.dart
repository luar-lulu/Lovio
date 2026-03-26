import '../../../shared/models/relationship.dart';
import '../../../shared/models/relationship_disconnect_request.dart';

abstract class RelationshipRepository {
  Future<Relationship?> getCurrentRelationship();

  Future<Relationship> createRelationship({required DateTime startDate});

  Future<Relationship> joinRelationship({required String inviteCode});

  Future<RelationshipDisconnectRequest?> getCurrentDisconnectRequest();

  Future<RelationshipDisconnectRequest> requestDisconnect();

  Future<void> cancelDisconnectRequest(String requestId);

  Future<void> confirmDisconnectRequest(String requestId);
}
