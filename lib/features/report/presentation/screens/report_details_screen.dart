import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/core/styling/app_text_styles.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';

class ReportDetailsScreen extends StatelessWidget {
  final Report report;

  const ReportDetailsScreen({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final activeStep = _statusStep(report);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        centerTitle: true,
        title: AppText.h2(s.reportDetails, fullWidth: false),
      ),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          _buildHeaderCard(context, s),
          SizedBox(height: 16.h),
          _buildTimelineCard(context, s, activeStep),
          SizedBox(height: 16.h),
          _buildBeforeAfterCard(context, s),
        ],
      ),
    );
  }

  int _statusStep(Report r) {
    if (r.isCompleted) return 3;
    if (r.status.trim() == 'تحت التصليح') return 2;
    return 1;
  }

  Widget _buildHeaderCard(BuildContext context, AppStrings s) {
    final (sevLabel, sevColor) = switch (report.severity) {
      'critical' => (
          s.isEnglish ? 'Critical' : 'عاجلة / خطيرة',
          AppColors.redError,
        ),
      'low' => (s.isEnglish ? 'Low' : 'منخفضة', AppColors.success),
      _ => (s.isEnglish ? 'Medium' : 'متوسطة', Colors.orange),
    };

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  report.localizedTitle(s.isEnglish),
                  style: AppTextStyles.h2(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: sevColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  sevLabel,
                  style: AppTextStyles.x3(color: sevColor)
                      .copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: report.id));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(s.copiedTicket),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${report.localizedTicketNumber(s.isEnglish)} · ${report.formattedDate}',
                  style: AppTextStyles.x3(color: AppColors.primary),
                ),
                SizedBox(width: 6.w),
                const Icon(
                  Icons.copy_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
          if (report.district.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              '${s.isEnglish ? 'District' : 'الحي'}: ${report.district}',
              style: AppTextStyles.x2(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white70
                    : AppColors.x1,
              ),
            ),
          ],
          if (report.department.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              '${s.department}: ${report.department}',
              style: AppTextStyles.x2(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white70
                    : AppColors.x1,
              ),
            ),
          ],
          if (report.description.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              report.description,
              style: AppTextStyles.x2(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineCard(BuildContext context, AppStrings s, int step) {
    final steps = s.isEnglish
        ? const ['Received', 'Under Review', 'Under Repair', 'Resolved']
        : const [
            'تم استلام البلاغ',
            'قيد المراجعة',
            'تحت التصليح',
            'تم التصليح',
          ];

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.h2(
            s.timeline,
            color: Theme.of(context).colorScheme.onSurface,
            fullWidth: false,
          ),
          SizedBox(height: 12.h),
          for (int i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 12.h),
              child: Row(
                children: [
                  Icon(
                    i <= step ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: i <= step ? AppColors.success : AppColors.x3,
                    size: 22.r,
                  ),
                  SizedBox(width: 10.w),
                  Text(
                    steps[i],
                    style: AppTextStyles.x1(
                      color: i <= step
                          ? Theme.of(context).colorScheme.onSurface
                          : AppColors.x3,
                    ).copyWith(
                      fontWeight:
                          i == step ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBeforeAfterCard(BuildContext context, AppStrings s) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.x1(
            s.beforeRepair,
            color: Theme.of(context).colorScheme.onSurface,
            fullWidth: false,
          ),
          SizedBox(height: 8.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: report.imageUrl.trim().isNotEmpty
                ? Image.network(
                    report.imageUrl,
                    height: 180.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 120.h,
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: Icon(Icons.image_not_supported),
                      ),
                    ),
                  )
                : Container(
                    height: 120.h,
                    color: Colors.grey.shade200,
                    child: const Center(
                      child: Icon(Icons.image_not_supported),
                    ),
                  ),
          ),
          SizedBox(height: 16.h),
          AppText.x1(
            s.afterRepair,
            color: Theme.of(context).colorScheme.onSurface,
            fullWidth: false,
          ),
          SizedBox(height: 8.h),
          if (report.afterImageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: Image.network(
                report.afterImageUrl,
                height: 180.h,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 120.h,
                  color: Colors.grey.shade200,
                  child: const Center(child: Icon(Icons.image_not_supported)),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                s.pendingRepair,
                textAlign: TextAlign.center,
                style: AppTextStyles.x2(color: AppColors.x3),
              ),
            ),
        ],
      ),
    );
  }
}
