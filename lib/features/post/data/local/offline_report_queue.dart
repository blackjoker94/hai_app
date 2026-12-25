import 'dart:io';

import 'package:hai_app/core/services/file_service.dart';
import 'package:hai_app/core/services/firebase_auth_service.dart';
import 'package:hai_app/features/post/data/local/offline_report_draft.dart';
import 'package:hive_flutter/hive_flutter.dart';

class OfflineReportQueue {
  final FileService _fileService;
  final Box? _box;
  final FirebaseAuthService? _authService;

  OfflineReportQueue(
    this._fileService, {
    Box? box,
    FirebaseAuthService? authService,
  })  : _authService = authService,
        _box = box ??
            (Hive.isBoxOpen('offline_reports')
                ? Hive.box('offline_reports')
                : null);

  List<OfflineReportDraft> getPending() {
    final box = _box;
    if (box == null) return const [];
    return box.values
        .whereType<Map<dynamic, dynamic>>()
        .map(OfflineReportDraft.fromMap)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  int get pendingCount => _box?.length ?? 0;

  Future<OfflineReportDraft> enqueue({
    required File image,
    required double lat,
    required double lng,
    required String title,
    required String district,
    required String description,
    required String severity,
    required String department,
    Map<String, dynamic>? aiFeedback,
  }) async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    String persistedPath = image.path;

    try {
      if (await image.exists()) {
        final bytes = await image.readAsBytes();
        final saved = await _fileService.saveInDocuments(
          'offline_queue/report_$id.jpg',
          bytes,
        );
        persistedPath = saved.path;
      }
    } catch (_) {
      // Fall back to original path if documents copy fails in tests.
    }

    final draft = OfflineReportDraft(
      id: id,
      imagePath: persistedPath,
      lat: lat,
      lng: lng,
      title: title,
      district: district,
      description: description,
      severity: severity,
      department: department,
      aiFeedback: aiFeedback,
      ownerUid: _authService?.currentUserId,
      createdAt: DateTime.now(),
    );

    await _box?.put(id, draft.toMap());
    return draft;
  }

  Future<void> remove(OfflineReportDraft draft) async {
    await _box?.delete(draft.id);
    if (draft.imagePath.contains('offline_queue')) {
      await _fileService.deleteFile(File(draft.imagePath));
    }
  }
}
