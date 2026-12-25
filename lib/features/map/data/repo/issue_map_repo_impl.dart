import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hai_app/core/network/api_result.dart';
import 'package:hai_app/core/network/errors/error_mapper.dart';
import 'package:hai_app/core/network/errors/failure.dart';
import 'package:hai_app/features/map/domain/entity/map_issue.dart';
import 'package:hai_app/features/map/domain/repo/issue_map_repository.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';

class IssueMapRepoImpl implements IssueMapRepository {
  final FirebaseFirestore _firestore;
  final PostRepo _postRepo;

  IssueMapRepoImpl(this._firestore, this._postRepo);

  @override
  Future<ApiResult<List<MapIssue>>> fetchActiveIssues() async {
    try {
      final snapshot = await _firestore.collection('active_issues').get();
      final issues = <MapIssue>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final status = (data['status'] as String? ?? 'قيد المراجعه').trim();
        if (status == 'تم التصليح' || status == 'تم حل المشكلة يا بطل') {
          continue;
        }

        final lat = (data['lat'] as num?)?.toDouble();
        final lng = (data['long'] as num?)?.toDouble();
        if (lat == null ||
            lng == null ||
            lat.isNaN ||
            lng.isNaN ||
            lat < -90 ||
            lat > 90 ||
            lng < -180 ||
            lng > 180) {
          continue;
        }

        final upvotedRaw = data['upvotedBy'];
        final upvotedBy = upvotedRaw is List
            ? upvotedRaw.map((e) => e.toString()).toList()
            : <String>[];

        final createdRaw = data['createdAt'];
        final createdAt = createdRaw is Timestamp
            ? createdRaw.toDate()
            : (createdRaw is String ? DateTime.tryParse(createdRaw) : null);

        issues.add(
          MapIssue(
            id: doc.id,
            category: (data['category'] as String? ?? 'other').trim(),
            title: (data['title'] as String? ?? '').trim(),
            district: (data['district'] as String? ?? '').trim(),
            lat: lat,
            lng: lng,
            status: status,
            severity: (data['severity'] as String? ?? 'medium').trim(),
            upvotes: (data['upvotes'] as num?)?.toInt() ?? 1,
            upvotedBy: upvotedBy,
            createdAt: createdAt,
          ),
        );
      }

      return ApiSuccess(issues);
    } on FirebaseException catch (e) {
      return ApiFailure(mapFirebaseException(e));
    } catch (e) {
      return ApiFailure(ServerFailure('تعذّر تحميل خريطة البلاغات: $e'));
    }
  }

  @override
  Future<ApiResult<int>> upvoteIssue(String issueId) async {
    try {
      final points = await _postRepo.upvoteIssue(issueId);
      return ApiSuccess(points);
    } on Failure catch (f) {
      return ApiFailure(f);
    } catch (e) {
      return ApiFailure(ServerFailure(e.toString()));
    }
  }
}
