import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/features/map/domain/entity/map_issue.dart';

abstract class IssueMapRepository {
  Future<ApiResult<List<MapIssue>>> fetchActiveIssues();
  Future<ApiResult<int>> upvoteIssue(String issueId);
}
