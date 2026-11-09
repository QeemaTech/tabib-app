import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tabib_app/core/extension/app_extension.dart';
import 'package:tabib_app/core/utilities/custom_text_form_filed.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_practice_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_practice_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_view_model.dart';
import 'package:tabib_app/features/patient_flow/profile/presentation/widgets/profile_edit_actions_row.dart';
import 'package:tabib_app/features/patient_flow/profile/presentation/widgets/profile_labeled_field.dart';

class DoctorPracticeEditForm extends StatefulWidget {
  final DoctorPracticeEntity practice;
  final VoidCallback onCancel;

  const DoctorPracticeEditForm({
    super.key,
    required this.practice,
    required this.onCancel,
  });

  @override
  State<DoctorPracticeEditForm> createState() => _DoctorPracticeEditFormState();
}

class _DoctorPracticeEditFormState extends State<DoctorPracticeEditForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _consultationFeeController;
  late final TextEditingController _feeChatController;
  late final TextEditingController _feeVoiceController;
  late final TextEditingController _feeVideoController;
  late final TextEditingController _durationChatController;
  late final TextEditingController _durationVoiceController;
  late final TextEditingController _durationVideoController;

  @override
  void initState() {
    super.initState();
    final p = widget.practice;
    _consultationFeeController = TextEditingController(
      text: _formatNum(p.consultationFee),
    );
    _feeChatController = TextEditingController(text: _formatNum(p.feeChat));
    _feeVoiceController = TextEditingController(text: _formatNum(p.feeVoice));
    _feeVideoController = TextEditingController(text: _formatNum(p.feeVideo));
    _durationChatController = TextEditingController(
      text: p.durationChat != null ? '${p.durationChat}' : '',
    );
    _durationVoiceController = TextEditingController(
      text: p.durationVoice != null ? '${p.durationVoice}' : '',
    );
    _durationVideoController = TextEditingController(
      text: p.durationVideo != null ? '${p.durationVideo}' : '',
    );
  }

  String _formatNum(num? value) {
    if (value == null) return '';
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  @override
  void dispose() {
    _consultationFeeController.dispose();
    _feeChatController.dispose();
    _feeVoiceController.dispose();
    _feeVideoController.dispose();
    _durationChatController.dispose();
    _durationVoiceController.dispose();
    _durationVideoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final isUpdating = context.select<DoctorProfileViewModel, bool>(
      (vm) => vm.state.updatePracticeState.isLoading,
    );

    return Form(
      key: _formKey,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'profile.doctor.consultationFees'.tr(),
            style: theme.bold18.copyWith(color: theme.textColor600),
          ),
          const SizedBox(height: 12),
          ProfileLabeledField(
            label: 'profile.doctor.consultationFee'.tr(),
            child: CustomTextFormField(
              controller: _consultationFeeController,
              hintText: 'profile.doctor.consultationFee'.tr(),
              keyboardType: TextInputType.number,
              suffixWidget: Text(
                'common.currency'.tr(),
                style: theme.regular14.copyWith(color: theme.textColor300),
              ),
              validator: _positiveNumberValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.doctor.feeChat'.tr(),
            child: CustomTextFormField(
              controller: _feeChatController,
              hintText: 'profile.doctor.feeChat'.tr(),
              keyboardType: TextInputType.number,
              suffixWidget: Text(
                'common.currency'.tr(),
                style: theme.regular14.copyWith(color: theme.textColor300),
              ),
              validator: _positiveNumberValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.doctor.feeVoice'.tr(),
            child: CustomTextFormField(
              controller: _feeVoiceController,
              hintText: 'profile.doctor.feeVoice'.tr(),
              keyboardType: TextInputType.number,
              suffixWidget: Text(
                'common.currency'.tr(),
                style: theme.regular14.copyWith(color: theme.textColor300),
              ),
              validator: _positiveNumberValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'profile.doctor.feeVideo'.tr(),
            child: CustomTextFormField(
              controller: _feeVideoController,
              hintText: 'profile.doctor.feeVideo'.tr(),
              keyboardType: TextInputType.number,
              suffixWidget: Text(
                'common.currency'.tr(),
                style: theme.regular14.copyWith(color: theme.textColor300),
              ),
              validator: _positiveNumberValidator,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'profile.doctor.durations'.tr(),
            style: theme.bold18.copyWith(color: theme.textColor600),
          ),
          const SizedBox(height: 12),
          ProfileLabeledField(
            label: 'appointment.chatDuration'.tr(),
            child: CustomTextFormField(
              controller: _durationChatController,
              hintText: '24',
              keyboardType: TextInputType.number,
              suffixWidget: Text(
                'h',
                style: theme.regular14.copyWith(color: theme.textColor300),
              ),
              validator: _positiveIntValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'appointment.callDuration'.tr(),
            child: CustomTextFormField(
              controller: _durationVoiceController,
              hintText: '30',
              keyboardType: TextInputType.number,
              suffixWidget: Text(
                'min',
                style: theme.regular14.copyWith(color: theme.textColor300),
              ),
              validator: _positiveIntValidator,
            ),
          ),
          ProfileLabeledField(
            label: 'appointment.videoCallDuration'.tr(),
            child: CustomTextFormField(
              controller: _durationVideoController,
              hintText: '30',
              keyboardType: TextInputType.number,
              suffixWidget: Text(
                'min',
                style: theme.regular14.copyWith(color: theme.textColor300),
              ),
              validator: _positiveIntValidator,
            ),
          ),
          const SizedBox(height: 20),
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

  String? _positiveNumberValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validation.required'.tr();
    }
    final parsed = num.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return 'validation.required'.tr();
    }
    return null;
  }

  String? _positiveIntValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validation.required'.tr();
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return 'validation.required'.tr();
    }
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final consultationFee =
        num.tryParse(_consultationFeeController.text.trim());
    final feeChat = num.tryParse(_feeChatController.text.trim());
    final feeVoice = num.tryParse(_feeVoiceController.text.trim());
    final feeVideo = num.tryParse(_feeVideoController.text.trim());
    final durationChat = int.tryParse(_durationChatController.text.trim());
    final durationVoice = int.tryParse(_durationVoiceController.text.trim());
    final durationVideo = int.tryParse(_durationVideoController.text.trim());

    context.read<DoctorProfileViewModel>().updatePractice(
          UpdateDoctorPracticeRequest(
            consultationFee: consultationFee,
            feeChat: feeChat,
            feeVoice: feeVoice,
            feeVideo: feeVideo,
            durationChat: durationChat,
            durationVoice: durationVoice,
            durationVideo: durationVideo,
            durationCallMinutes: durationVoice ?? durationVideo,
          ),
        );
  }
}
