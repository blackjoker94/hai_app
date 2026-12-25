import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hai_app/core/di/injection.dart';
import 'package:hai_app/core/helpers/route_names.dart';
import 'package:hai_app/core/l10n/app_strings.dart';
import 'package:hai_app/core/styling/app_colors.dart';
import 'package:hai_app/core/styling/app_images.dart';
import 'package:hai_app/core/styling/app_padding.dart';
import 'package:hai_app/core/styling/app_text.dart';
import 'package:hai_app/features/auth/presentation/cubits/auth_cubit/auth_cubit.dart';
import 'package:hai_app/features/auth/presentation/cubits/auth_cubit/auth_state.dart';
import 'package:hai_app/features/auth/presentation/widgets/app_textfield.dart';
import 'package:hai_app/features/welcomeboard/presentation/widgets/app_button.dart';
import 'package:hive_flutter/hive_flutter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _rememberMeKey = 'remember_me';
  static const _rememberedEmailKey = 'remembered_email';

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    if (Hive.isBoxOpen('cached')) {
      final box = Hive.box('cached');
      _rememberMe = box.get(_rememberMeKey) as bool? ?? false;
      if (_rememberMe) {
        final savedEmail = box.get(_rememberedEmailKey) as String? ?? '';
        emailController.text = savedEmail;
      }
    }
  }

  Future<void> _persistRememberMe() async {
    if (!Hive.isBoxOpen('cached')) return;
    final box = Hive.box('cached');
    await box.put(_rememberMeKey, _rememberMe);
    if (_rememberMe) {
      await box.put(_rememberedEmailKey, emailController.text.trim());
    } else {
      await box.delete(_rememberedEmailKey);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocProvider(
      create: (_) => getIt<AuthCubit>(),
      child: Scaffold(
        body: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) async {
            if (state is LoginSuccess) {
              await _persistRememberMe();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                RouteNames.homeRoot,
                (route) => false,
              );
            }

            if (state is LoginError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.error)),
              );
            }

            if (state is PasswordResetSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني'),
                  backgroundColor: AppColors.success,
                ),
              );
            }

            if (state is PasswordResetError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.error)),
              );
            }
          },
          builder: (context, state) {
            final cubit = context.read<AuthCubit>();

            return Padding(
              padding: AppPadding.symmetricPadding(16, 50),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    AppText.h1(
                      'مرحبًا بك في حي',
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                    SizedBox(height: 16.h),

                    AppText.x1(
                      'سجّل الدخول لمتابعة بلاغاتك، وتتبع حالة الإصلاحات لحظة بلحظة، وساهم في تحسين حيّك',
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white70
                          : AppColors.h2,
                    ),

                    SizedBox(height: 90.h),

                    AppTextfield(
                      hintText: 'ادخل بريدك الإلكتروني',
                      svgIconPath: AppImages.email,
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),

                    SizedBox(height: 28.h),

                    AppTextfield(
                      hintText: 'ادخل كلمه المرور',
                      svgIconPath: AppImages.password,
                      obscureText: true,
                      controller: passwordController,
                    ),

                    SizedBox(height: 28.h),

                    state is LoginLoading
                        ? const CircularProgressIndicator()
                        : AppButton(
                            text: 'تسجيل الدخول',
                            onTap: () {
                              final email = emailController.text.trim();
                              final password = passwordController.text.trim();
                              if (email.isEmpty || !email.contains('@')) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('يرجى إدخال بريد إلكتروني صحيح'),
                                  ),
                                );
                                return;
                              }
                              if (password.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('يرجى إدخال كلمة المرور'),
                                  ),
                                );
                                return;
                              }
                              cubit.emitLoginStates(
                                email: email,
                                password: password,
                              );
                            },
                          ),

                    SizedBox(height: 23.h),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      textDirection: TextDirection.rtl,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: _rememberMe,
                              activeColor: AppColors.primary,
                              side: const BorderSide(
                                width: 1.3,
                                color: AppColors.x3,
                              ),
                              visualDensity: VisualDensity.compact,
                              onChanged: (value) {
                                setState(() => _rememberMe = value ?? false);
                              },
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            AppText.x3(
                              s.rememberMe,
                              fullWidth: false,
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => _showForgotPasswordDialog(context, cubit),
                          child: AppText.x2(
                            s.forgotPassword,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            fullWidth: false,
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 36.h),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Padding(
                          padding: AppPadding.startPadding(4),
                          child: AppText.x3(
                            'هل لا تمتلك حساب؟',
                            fullWidth: false,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              RouteNames.signup,
                            );
                          },
                          child: AppText.x3(
                            'انضم لنا',
                            color: AppColors.primary,
                            fullWidth: false,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showForgotPasswordDialog(BuildContext context, AuthCubit cubit) {
    final resetController = TextEditingController(
      text: emailController.text.trim(),
    );
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('إعادة تعيين كلمة المرور'),
        content: TextField(
          controller: resetController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            hintText: 'أدخل بريدك الإلكتروني',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final email = resetController.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('يرجى إدخال بريد إلكتروني صحيح')),
                );
                return;
              }
              Navigator.pop(dialogCtx);
              cubit.sendPasswordResetEmail(email);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('إرسال', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ).then((_) => resetController.dispose());
  }
}
