// lib/features/home/presentation/my_reports/cubit/reports_state.dart

import 'package:hai_app/features/home/data/models/report_model.dart';

enum ReportsStatus { initial, loading, success, failure }

class ReportsState {
  final ReportsStatus status;
  final List<Report> allReports;
  final int selectedFilterIndex; // 0 = all  |  1 = ongoing  |  2 = completed
  final String searchQuery;
  final String selectedSeverity; // 'all' | 'critical' | 'medium' | 'low'
  final String? errorMessage;

  const ReportsState({
    this.status = ReportsStatus.initial,
    this.allReports = const [],
    this.selectedFilterIndex = 0,
    this.searchQuery = '',
    this.selectedSeverity = 'all',
    this.errorMessage,
  });

  List<Report> get filteredReports {
    final q = searchQuery.trim().toLowerCase();
    return allReports.where((r) {
      final matchesStatus = switch (selectedFilterIndex) {
        1 => !r.isCompleted,
        2 => r.isCompleted,
        _ => true,
      };
      if (!matchesStatus) return false;

      final matchesSeverity = selectedSeverity == 'all' ||
          r.severity.trim().toLowerCase() == selectedSeverity;
      if (!matchesSeverity) return false;

      if (q.isEmpty) return true;
      return r.rawTitle.toLowerCase().contains(q) ||
          r.displayTitle.toLowerCase().contains(q) ||
          r.localizedTitle(true).toLowerCase().contains(q) ||
          r.district.toLowerCase().contains(q) ||
          r.description.toLowerCase().contains(q) ||
          r.department.toLowerCase().contains(q) ||
          r.id.toLowerCase().contains(q);
    }).toList();
  }

  ReportsState copyWith({
    ReportsStatus? status,
    List<Report>? allReports,
    int? selectedFilterIndex,
    String? searchQuery,
    String? selectedSeverity,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReportsState(
      status: status ?? this.status,
      allReports: allReports ?? this.allReports,
      selectedFilterIndex: selectedFilterIndex ?? this.selectedFilterIndex,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedSeverity: selectedSeverity ?? this.selectedSeverity,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}