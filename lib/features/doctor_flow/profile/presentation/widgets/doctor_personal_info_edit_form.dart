import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tabib_app/core/app_services/image_picker_services.dart';
import 'package:tabib_app/core/di/di.dart';
import 'package:tabib_app/core/utilities/custom_text_form_filed.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_view_model.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doctor_profile_header_card.dart';
import 'package:tabib_app/features/patient_flow/profile/presentation/widgets/profile_edit_actions_row.dart';
import 'package:tabib_app/features/patient_flow/profile/presentation/widgets/profile_labeled_field.dart';

class DoctorPersonalInfoEditForm extends StatefulWidget {
  final DoctorProfileEntity profile;
  final VoidCallback onCancel;

  const DoctorPersonalInfoEditForm({
    super.key,
    required this.profile,
    required this.onCancel,
  });

  @override
  State<DoctorPersonalInfoEditForm> createState() =>
      _DoctorPersonalInfoEditFormState();
}

class _DoctorPersonalInfoEditFormState
    extends State<DoctorPersonalInfoEditForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameArController;
  late final TextEditingController _fullNameEnController;
  late final TextEditingController _emailController;
  late final TextEditingController _experienceYearsController;
  late final TextEditingController _professionalTitleController;
  late final TextEditingController _bioArController;
  late final TextEditingController _bioEnController;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _fullNameArController = TextEditingController(text: profile.fullNameAr);
    _fullNameEnController = TextEditingController(text: profile.fullNameEn);
    _emailController = TextEditingController(text: profile.email);
    _experienceYearsController = TextEditingController(
      text: profile.experienceYears > 0 ? '${profile.experienceYears}' : '',
    );
    _professionalTitleController = TextEditingController(
      text: profile.professionalTitle,
    );
    _bioArController = TextEditingController(text: profile.bioAr);
    _bioEnController = TextEditingController(text: profile.bioEn);
  }

  @override
  void dispose() {
    _fullNameArController.dispose();
    _fullNameEnController.dispose();
    _emailController.dispose();
    _experienceYearsController.dispose();
    _professionalTitleController.dispose();
    _bioArController.dispose();
    _bioEnController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUpdating = context.select<DoctorProfileViewModel, bool>(
      (vm) => vm.state.updatePersonalState.isLoading,
    );
    final isAvatarUploading = context.select<DoctorProfileViewModel, bool>(
      (vm) => vm.state.avatarState.isLoading,
    );

    return Form(
      key: _formKey,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          DoctorProfileHeaderCard(
            profile: widget.profile,
            isAvatarUploading: isAvatarUploading,
            onPickAvatar: () async {
              final file = await getIt<ImagePickerServices>().pickImage();
              if (!context.mounted || file == null) return;
              context.read<DoctorProfileViewModel>().updateAvatar(file.path);
            },
          ),
          const SizedBox(height: 20),
          ProfileLabeledField(
            label: 'profile.personal.fullNameAr'.tr(),
            child: CustomTextFormField(
              controller: _fullNameArController,
              hintText: 'profile.personal.fullNameAr'.tr(),
              validator: _requiredValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.personal.fullNameEn'.tr(),
            child: CustomTextFormField(
              controller: _fullNameEnController,
              hintText: 'profile.personal.fullNameEn'.tr(),
              validator: _requiredValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.personal.email'.tr(),
            child: CustomTextFormField(
              controller: _emailController,
              hintText: 'profile.personal.email'.tr(),
              keyboardType: TextInputType.emailAddress,
              validator: _emailValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.doctor.experienceYears'.tr(),
            child: CustomTextFormField(
              controller: _experienceYearsController,
              hintText: 'profile.doctor.experienceYears'.tr(),
              keyboardType: TextInputType.number,
              validator: _positiveIntValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.doctor.professionalTitle'.tr(),
            child: CustomTextFormField(
              controller: _professionalTitleController,
              hintText: 'CONSULTANT, SPECIALIST...',
              validator: _requiredValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.doctor.bioAr'.tr(),
            child: CustomTextFormField(
              controller: _bioArController,
              hintText: 'profile.doctor.bioAr'.tr(),
              maxLines: 3,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.doctor.bioEn'.tr(),
            child: CustomTextFormField(
              controller: _bioEnController,
              hintText: 'profile.doctor.bioEn'.tr(),
              maxLines: 3,
            ),
          ),
          const SizedBox(height: 16),
          ProfileEditActionsRow(
            isUpdating: isUpdating,
            onCancel: widget.onCancel,
            onSave: _submit,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validation.required'.tr();
    }
    return null;
  }

  String? _emailValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validation.email.required'.tr();
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'validation.email.invalid'.tr();
    }
    return null;
  }

  String? _positiveIntValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validation.required'.tr();
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return 'validation.required'.tr();
    }
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final years = int.tryParse(_experienceYearsController.text.trim()) ?? 0;
    context.read<DoctorProfileViewModel>().updatePersonalProfile(
          fullNameAr: _fullNameArController.text,
          fullNameEn: _fullNameEnController.text,
          bioAr: _bioArController.text,
          bioEn: _bioEnController.text,
          experienceYears: years,
          professionalTitle: _professionalTitleController.text,
          email: _emailController.text,
        );
  }
}
