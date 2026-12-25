import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/helpers/route_names.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/services/report_triage_service.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/features/post/data/models/prediction_result.dart';
import 'package:hai_app/features/post/data/repo/post_repo.dart';
import 'package:hai_app/features/post/presentation/cubit/post_cubit/post_cubit.dart';
import 'package:hai_app/features/post/presentation/cubit/post_cubit/post_state.dart';

class PostScreen extends StatelessWidget {
  const PostScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<PostCubit>()..checkLocationOnEntry(),
      child: const _PostView(),
    );
  }
}

class _PostView extends StatefulWidget {
  const _PostView();

  @override
  State<_PostView> createState() => _PostViewState();
}

class _PostViewState extends State<_PostView> with WidgetsBindingObserver {
  final TextEditingController _descriptionController = TextEditingController();
  bool _waitingForLocationSettings = false;
  bool _isLocationDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _waitingForLocationSettings &&
        mounted) {
      _waitingForLocationSettings = false;
      context.read<PostCubit>().checkLocationOnEntry();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: AppText.h2(s.reportIssue, fullWidth: false),
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
      ),
      body: BlocConsumer<PostCubit, PostState>(
        listener: (context, state) {
          if (state is PostSuccess) {
            Navigator.pushReplacementNamed(
              context,
              RouteNames.chat,
              arguments: {'reportLabel': state.reportLabel},
            );
          }

          if (state is PostDuplicateConfirmed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  s.isEnglish
                      ? 'Issue confirmed! +10 pts (Total: ${state.updatedPoints})'
                      : 'تم تأكيد المشكلة بنجاح! +10 نقاط (رصيدك: ${state.updatedPoints})',
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
            Navigator.pop(context);
          }

          if (state is PostQueuedOffline) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(s.savedOffline),
                backgroundColor: Colors.orange,
                behavior: SnackBarBehavior.floating,
              ),
            );
            Navigator.pop(context);
          }

          if (state is PostClassificationFailed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  s.isEnglish
                      ? 'Could not auto-detect category — please select one below.'
                      : 'لم يتم التعرف تلقائيًا على المشكلة — يمكنك اختيار التصنيف يدويًا بالأسفل.',
                ),
                backgroundColor: Colors.orange,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }

          if (state is PostError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }

          if (state is PostLocationDisabled) {
            _showLocationDialog(context, state.reason);
          }
        },
        builder: (context, state) {
          if (state is PostLocationDisabled) {
            return const SizedBox.shrink();
          }

          final cubit = context.read<PostCubit>();
          final isSubmitting = state is PostLoading;
          final isClassifying = state is PostClassifying;

          final File? imageFile = switch (state) {
            PostClassifying s => s.image,
            PostClassified s => s.image,
            PostClassificationFailed s => s.image,
            PostFetchingLocation s => s.image,
            PostLocationFetched s => s.image,
            _ => null,
          };

          final PredictionResult? prediction = switch (state) {
            PostClassified s => s.prediction,
            PostFetchingLocation s => s.prediction,
            PostLocationFetched s => s.prediction,
            _ => null,
          };

          final ReportTriageResult? triage = switch (state) {
            PostClassified s => s.triage,
            PostFetchingLocation s => s.triage,
            PostLocationFetched s => s.triage,
            _ => null,
          };

          final isFetchingLocation = state is PostFetchingLocation;
          final locationFetched =
              state is PostLocationFetched ? state : null;
          final showCategoryPicker = state is PostClassificationFailed ||
              (prediction != null &&
                  (prediction.isBorderline || prediction.isManualOverride));

          return SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ─── Image Preview Area ───────────────────────────────────
                GestureDetector(
                  onTap: (isSubmitting || isClassifying)
                      ? null
                      : () => _showImageSourceSheet(context, cubit),
                  child: Container(
                    height: 220.h,
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: AppColors.x3, width: 1.5),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        imageFile != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(14.r),
                                child: Image.file(
                                  imageFile,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    size: 52.sp,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(height: 10.h),
                                  AppText.x2(
                                    s.isEnglish
                                        ? 'Tap to pick an image'
                                        : 'اضغط لاختيار صورة',
                                    color: AppColors.x3,
                                    fullWidth: false,
                                  ),
                                ],
                              ),
                        if (isClassifying)
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                                SizedBox(height: 12.h),
                                AppText.x2(
                                  s.isEnglish
                                      ? 'Analyzing image...'
                                      : 'جارٍ تحليل الصورة...',
                                  color: Colors.white,
                                  fullWidth: false,
                                ),
                              ],
                            ),
                          ),
                        if (prediction != null)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.verified,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    prediction.isManualOverride
                                        ? prediction.localizedLabel(s.isEnglish)
                                        : '${prediction.localizedLabel(s.isEnglish)} · ${prediction.confidencePercent}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16.h),

                // ─── Pick Buttons ─────────────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.photo_library_outlined,
                        label: s.gallery,
                        onTap: (isSubmitting || isClassifying)
                            ? null
                            : () => cubit.pickImage(fromCamera: false),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.camera_alt_outlined,
                        label: s.camera,
                        onTap: (isSubmitting || isClassifying)
                            ? null
                            : () => cubit.pickImage(fromCamera: true),
                      ),
                    ),
                  ],
                ),

                // ─── Category Confirmation / Manual Fallback ───────────────
                if (showCategoryPicker) ...[
                  SizedBox(height: 14.h),
                  AppText.x2(
                    s.confirmCategory,
                    color: Theme.of(context).colorScheme.onSurface,
                    fullWidth: false,
                  ),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 8.w,
                    children: [
                      _categoryChip(
                        cubit,
                        'trash',
                        s.isEnglish ? 'Trash' : 'قمامة',
                        prediction?.label.toLowerCase() == 'trash',
                      ),
                      _categoryChip(
                        cubit,
                        'flood',
                        s.isEnglish ? 'Flooding' : 'فيضان',
                        prediction?.label.toLowerCase() == 'flood',
                      ),
                      _categoryChip(
                        cubit,
                        'road',
                        s.isEnglish ? 'Road Damage' : 'تلف في الطريق',
                        prediction?.label.toLowerCase() == 'road',
                      ),
                    ],
                  ),
                ],

                // ─── Optional Description + Live Triage Preview ───────────
                if (prediction != null) ...[
                  SizedBox(height: 14.h),
                  TextField(
                    controller: _descriptionController,
                    maxLines: 2,
                    maxLength: 500,
                    enabled: !isSubmitting,
                    onChanged: cubit.updateDescription,
                    decoration: InputDecoration(
                      hintText: s.descriptionHint,
                      filled: true,
                      fillColor: Theme.of(context).cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                  if (triage != null) ...[
                    SizedBox(height: 10.h),
                    _TriageBanner(triage: triage, s: s),
                  ],
                ],

                SizedBox(height: 16.h),

                // ─── Location Button ──────────────────────────────────────
                if (prediction != null)
                  SizedBox(
                    height: 50.h,
                    child: OutlinedButton.icon(
                      onPressed: (isSubmitting || isFetchingLocation)
                          ? null
                          : cubit.fetchLocation,
                      icon: isFetchingLocation
                          ? SizedBox(
                              width: 18.w,
                              height: 18.h,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : Icon(
                              locationFetched != null
                                  ? Icons.location_on
                                  : Icons.my_location,
                              color: AppColors.primary,
                            ),
                      label: Text(
                        isFetchingLocation
                            ? (s.isEnglish
                                ? 'Detecting location...'
                                : 'جارٍ تحديد الموقع...')
                            : locationFetched != null
                                ? '${locationFetched.district} (${locationFetched.lat.toStringAsFixed(4)}, ${locationFetched.lng.toStringAsFixed(4)})'
                                : s.detectLocation,
                        style: const TextStyle(color: AppColors.primary),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: locationFetched != null
                              ? AppColors.primary
                              : AppColors.x3,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  ),

                // ─── Nearby Duplicate Confirmation Banner ─────────────────
                if (locationFetched?.nearbyDuplicate != null) ...[
                  SizedBox(height: 14.h),
                  _DuplicateBanner(
                    duplicate: locationFetched!.nearbyDuplicate!,
                    s: s,
                    isSubmitting: isSubmitting,
                    onConfirm: cubit.confirmDuplicate,
                  ),
                ],

                SizedBox(height: 24.h),

                // ─── Submit Button ────────────────────────────────────────
                SizedBox(
                  height: 52.h,
                  child: ElevatedButton(
                    onPressed: (isSubmitting || locationFetched == null)
                        ? null
                        : cubit.submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      disabledBackgroundColor:
                          AppColors.x3.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: isSubmitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : AppText.h2(
                            s.submit,
                            color: Colors.white,
                            fullWidth: false,
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  ChoiceChip _categoryChip(
    PostCubit cubit,
    String value,
    String label,
    bool selected,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.primary.withValues(alpha: 0.2),
      onSelected: (_) => cubit.selectManualCategory(value),
    );
  }

  void _showLocationDialog(BuildContext context, LocationBlockReason reason) {
    if (_isLocationDialogOpen) return;
    _isLocationDialogOpen = true;
    final s = AppStrings.of(context);
    final isPermanent =
        reason == LocationBlockReason.permissionPermanentlyDenied;
    final isServiceOff = reason == LocationBlockReason.serviceOff;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        title: Row(
          children: [
            const Icon(Icons.location_off, color: Colors.red),
            SizedBox(width: 8.w),
            Text(s.isEnglish ? 'Location Required' : 'الموقع مطلوب'),
          ],
        ),
        content: Text(
          isServiceOff
              ? (s.isEnglish
                  ? 'Please enable GPS in device settings to continue.'
                  : 'يرجى تفعيل خدمة GPS من إعدادات الجهاز للمتابعة.')
              : isPermanent
                  ? (s.isEnglish
                      ? 'Location permission is permanently denied. Please enable it in app settings.'
                      : 'تم رفض الإذن بشكل دائم. يرجى تفعيله من إعدادات التطبيق.')
                  : (s.isEnglish
                      ? 'This screen requires location permission to continue.'
                      : 'هذه الشاشة تحتاج إلى إذن الموقع للمتابعة.'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              s.isEnglish ? 'Back' : 'رجوع',
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              _waitingForLocationSettings = true;
              Navigator.of(dialogCtx).pop();
              if (isServiceOff) {
                await Geolocator.openLocationSettings();
              } else {
                await Geolocator.openAppSettings();
              }
            },
            child: Text(
              isServiceOff
                  ? (s.isEnglish ? 'Open Settings' : 'فتح الإعدادات')
                  : (s.isEnglish ? 'Open App Settings' : 'فتح إعدادات التطبيق'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    ).whenComplete(() {
      _isLocationDialogOpen = false;
    });
  }

  void _showImageSourceSheet(BuildContext context, PostCubit cubit) {
    final s = AppStrings.of(context);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading:
                  const Icon(Icons.photo_library, color: AppColors.primary),
              title: Text(s.chooseFromGallery),
              onTap: () {
                Navigator.pop(context);
                cubit.pickImage(fromCamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primary),
              title: Text(s.takePhoto),
              onTap: () {
                Navigator.pop(context);
                cubit.pickImage(fromCamera: true);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TriageBanner extends StatelessWidget {
  final ReportTriageResult triage;
  final AppStrings s;

  const _TriageBanner({required this.triage, required this.s});

  @override
  Widget build(BuildContext context) {
    final sevColor = switch (triage.severity) {
      ReportSeverity.critical => AppColors.redError,
      ReportSeverity.medium => Colors.orange,
      ReportSeverity.low => AppColors.success,
    };
    final sevText =
        s.isEnglish ? triage.severity.englishLabel : triage.severity.arabicLabel;
    final deptText = s.isEnglish ? triage.departmentEn : triage.departmentAr;

    return Container(
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: sevColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: sevColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, color: sevColor, size: 20.r),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              '${s.severity}: $sevText · ${s.department}: $deptText',
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _DuplicateBanner extends StatelessWidget {
  final NearbyDuplicateIssue duplicate;
  final AppStrings s;
  final bool isSubmitting;
  final VoidCallback onConfirm;

  const _DuplicateBanner({
    required this.duplicate,
    required this.s,
    required this.isSubmitting,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.amber.shade700),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${s.duplicateFound} (${duplicate.distanceMeters.round()}m · ${s.isEnglish ? '${duplicate.upvotes} confirmations' : '${duplicate.upvotes} تأكيد'})',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13.sp,
            ),
          ),
          SizedBox(height: 8.h),
          ElevatedButton(
            onPressed: isSubmitting ? null : onConfirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade800,
            ),
            child: Text(
              s.upvoteExisting,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ActionButton({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: AppColors.primary),
      label: Text(label, style: const TextStyle(color: AppColors.primary)),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}
