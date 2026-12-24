import 'package:country_code_picker/country_code_picker.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tabib_app/core/constant/assets_manager.dart';
import 'package:tabib_app/core/extension/app_extension.dart';
import 'package:tabib_app/core/routes/routes.dart';
import 'package:tabib_app/core/utilities/app_validator.dart';
import 'package:tabib_app/core/utilities/custom_image_view.dart';
import 'package:tabib_app/core/utilities/custom_text_form_filed.dart';
import 'package:tabib_app/core/utilities/custom_toast.dart';
import 'package:tabib_app/core/utilities/password_text_field.dart';
import 'package:tabib_app/features/patient_flow/auth/data/models/request/login_request.dart';
import 'package:tabib_app/features/patient_flow/auth/presentation/view/forgot_password_view.dart';
import 'package:tabib_app/features/patient_flow/auth/presentation/view/otp_bottom_sheet.dart';
import 'package:tabib_app/features/patient_flow/auth/presentation/view_model/auth_constants.dart';
import 'package:tabib_app/features/patient_flow/auth/presentation/view_model/auth_state.dart';
import 'package:tabib_app/features/patient_flow/auth/presentation/view_model/auth_view_model.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late TextEditingController phoneController;
  late TextEditingController passwordController;

  @override
  void initState() {
    super.initState();
    phoneController = TextEditingController();
    passwordController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authViewModel = context.read<PatientAuthViewModel>();
      if (authViewModel.state.countryCode == null) {
        authViewModel.setCountryCode('+252');
      }
    });
  }

  @override
  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _showOtpSheet(BuildContext context) {
    final authViewModel = context.read<PatientAuthViewModel>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: authViewModel,
        child: const OtpBottomSheet(),
      ),
    );
  }

  void _enterApp(BuildContext context, AuthState state) {
    TextInput.finishAutofillContext();
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.mainLayoutView,
      (route) => false,
      arguments: AuthRole.toUi(state.role),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return MultiBlocListener(
      listeners: [
        BlocListener<PatientAuthViewModel, AuthState>(
          listenWhen: (previous, current) =>
              previous.loginModel != current.loginModel,
          listener: (context, state) {
            if (state.loginModel.isError) {
              CustomToast.error(context, state.loginModel.errorMessage ?? '');
            }
            if (state.loginModel.isLoaded) {
              _enterApp(context, state);
            }
          },
        ),
        BlocListener<PatientAuthViewModel, AuthState>(
          listenWhen: (previous, current) =>
              previous.sendOtpModel != current.sendOtpModel,
          listener: (context, state) {
            if (state.sendOtpModel.isError && state.openVerificationSheet) {
              context.read<PatientAuthViewModel>().setOpenVerificationSheet(
                false,
              );
              CustomToast.error(context, state.sendOtpModel.errorMessage ?? '');
            }
            if (state.sendOtpModel.isLoaded && state.openVerificationSheet) {
              context.read<PatientAuthViewModel>().setOpenVerificationSheet(
                false,
              );
              _showOtpSheet(context);
            }
          },
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              PositionedDirectional(
                start: 0,
                top: 60,
                child: CustomImageView(imagePath: AssetsManager.alba),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: AutofillGroup(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 66),
                          Align(
                            alignment: Alignment.topCenter,
                            child: CustomImageView(
                              imagePath: AssetsManager.logo,
                              height: 150,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 36),
                          Text(
                            "auth.login.welcomeBack".tr(),
                            style: theme.medium20.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "auth.login.subtitle".tr(),
                            style: theme.medium16.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.textColor300,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            "auth.login.phoneNumber".tr(),
                            style: theme.bold18.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              // const SizedBox(width: 10),
                              Expanded(
                                child: CustomTextFormField(
                                  validator: (v) => AppValidator.phone(
                                    v,
                                    context
                                        .read<PatientAuthViewModel>()
                                        .state
                                        .countryCode,
                                  ),
                                  hintText: "auth.signUp.enterPhone".tr(),
                                  controller: phoneController,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [
                                    AutofillHints.telephoneNumber,
                                  ],
                                  padding: const EdgeInsets.only(
                                    left: 16,
                                    right: 16,
                                    top: 5,
                                    bottom: 5,
                                  ),
                                  keyboardType: TextInputType.phone,
                                  suffixWidget: CountryCodePicker(
                                    margin: const EdgeInsets.all(5),
                                    flagWidth: 16,
                                    showFlag: true,
                                    onChanged: (country) {
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                            if (mounted &&
                                                phoneController
                                                    .text
                                                    .isNotEmpty) {
                                              _formKey.currentState?.validate();
                                            }
                                          });
                                      context
                                          .read<PatientAuthViewModel>()
                                          .setCountryCode(
                                            country.dialCode ?? '',
                                          );
                                    },
                                    initialSelection: 'so',
                                    favorite: const ['+252', 'FR'],
                                    showOnlyCountryWhenClosed: true,
                                    alignLeft: false,
                                    padding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "auth.login.password".tr(),
                            style: theme.bold18.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 12),
                          PasswordTextField(
                            controller: passwordController,
                            hintText: "auth.login.enterPassword".tr(),
                            validator: AppValidator.password,
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              onPressed: () {
                                final authViewModel = context
                                    .read<PatientAuthViewModel>();
                                authViewModel.setPhone(
                                  phoneController.text.trim(),
                                );
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider.value(
                                      value: authViewModel,
                                      child: const ForgotPasswordView(),
                                    ),
                                  ),
                                );
                              },
                              child: Text("auth.login.forgotPassword".tr()),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                if (!_formKey.currentState!.validate()) return;
                                final authViewModel = context
                                    .read<PatientAuthViewModel>();
                                authViewModel.login(
                                  PatientLoginRequest(
                                    phone: phoneController.text.trim(),
                                    countryCode:
                                        authViewModel.state.countryCode,
                                    password: passwordController.text,
                                    role: authViewModel.state.role,
                                  ),
                                );
                              },
                              child:
                                  BlocBuilder<PatientAuthViewModel, AuthState>(
                                    builder: (context, state) {
                                      return state.loginModel.isLoading
                                          ? SizedBox(
                                              height: 24,
                                              width: 24,
                                              child: CircularProgressIndicator(
                                                color: theme.whiteColor,
                                              ),
                                            )
                                          : Text("auth.login.loginButton".tr());
                                    },
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
