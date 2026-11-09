import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:tabib_app/core/di/di.dart';
import 'package:tabib_app/core/extension/app_extension.dart';
import 'package:tabib_app/core/utilities/custom_toast.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_practice_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_state.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_view_model.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doctor_practice_edit_form.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doctor_profile_fee_chip.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/patient_profile_detail_row.dart';

class DoctorPracticeView extends StatelessWidget {
  const DoctorPracticeView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<DoctorProfileViewModel>()..loadPractice(),
      child: const _DoctorPracticeBody(),
    );
  }
}

class _DoctorPracticeBody extends StatefulWidget {
  const _DoctorPracticeBody();

  @override
  State<_DoctorPracticeBody> createState() => _DoctorPracticeBodyState();
}

class _DoctorPracticeBodyState extends State<_DoctorPracticeBody> {
  bool _isEditing = false;

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;

    return BlocListener<DoctorProfileViewModel, DoctorProfileState>(
      listenWhen: (previous, current) =>
          previous.updatePracticeState != current.updatePracticeState,
      listener: (context, state) {
        final updateState = state.updatePracticeState;
        if (updateState.isLoaded) {
          CustomToast.success(
            context,
            'profile.doctor.practiceUpdateSuccess'.tr(),
          );
          context.read<DoctorProfileViewModel>().resetUpdatePracticeState();
          setState(() => _isEditing = false);
        } else if (updateState.isError) {
          CustomToast.error(
            context,
            updateState.errorMessage ?? 'errors.unknown'.tr(),
          );
          context.read<DoctorProfileViewModel>().resetUpdatePracticeState();
        }
      },
      child: Scaffold(
        backgroundColor: theme.backgroundColor,
        appBar: AppBar(
          backgroundColor: theme.whiteColor,
          elevation: 0,
          centerTitle: true,
          title: Text(
            _isEditing
                ? 'profile.personal.editTitle'.tr()
                : 'profile.doctor.practiceSettings'.tr(),
            style: theme.bold18.copyWith(color: theme.textColor600),
          ),
          actions: [
            if (!_isEditing)
              BlocBuilder<DoctorProfileViewModel, DoctorProfileState>(
                buildWhen: (previous, current) =>
                    previous.practiceState != current.practiceState,
                builder: (context, state) {
                  if (!state.practiceState.isLoaded) {
                    return const SizedBox.shrink();
                  }
                  return IconButton(
                    onPressed: () => setState(() => _isEditing = true),
                    icon: Icon(Icons.edit_outlined, color: theme.primaryColor),
                  );
                },
              ),
          ],
        ),
        body: BlocBuilder<DoctorProfileViewModel, DoctorProfileState>(
          buildWhen: (previous, current) =>
              previous.practiceState != current.practiceState,
          builder: (context, state) {
            final practiceState = state.practiceState;
            if (practiceState.isLoading || practiceState.isInitial) {
              return const _DoctorPracticeLoadingWidget();
            }
            if (practiceState.isError) {
              return _DoctorPracticeErrorWidget(
                message: practiceState.errorMessage ?? '',
              );
            }
            final practice = practiceState.data!;
            if (_isEditing) {
              return DoctorPracticeEditForm(
                practice: practice,
                onCancel: () => setState(() => _isEditing = false),
              );
            }
            return _DoctorPracticeSuccessWidget(practice: practice);
          },
        ),
      ),
    );
  }
}

class _DoctorPracticeLoadingWidget extends StatelessWidget {
  const _DoctorPracticeLoadingWidget();

  @override
  Widget build(BuildContext context) {
    const placeholder = DoctorPracticeEntity(
      mainSpecialtyId: '',
      subSpecialtyIds: [],
      specialties: [],
      subSpecialties: [],
      consultationFee: 50,
      feeChat: 20,
      feeVoice: 30,
      feeVideo: 40,
      durationChat: 24,
      durationVoice: 30,
      durationVideo: 30,
      isOnline: true,
      ratingAvg: 4.8,
      ratingCount: 20,
    );
    return const Skeletonizer(
      enabled: true,
      child: _DoctorPracticeSuccessWidget(practice: placeholder),
    );
  }
}

class _DoctorPracticeErrorWidget extends StatelessWidget {
  final String message;

  const _DoctorPracticeErrorWidget({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return RefreshIndicator(
      color: theme.primaryColor,
      onRefresh: () => context.read<DoctorProfileViewModel>().refreshPractice(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.regular14.copyWith(color: theme.textColor300),
                  ),
                  IconButton(
                    onPressed: () =>
                        context.read<DoctorProfileViewModel>().loadPractice(),
                    icon: Icon(Icons.refresh, color: theme.primaryColor),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctorPracticeSuccessWidget extends StatelessWidget {
  final DoctorPracticeEntity practice;

  const _DoctorPracticeSuccessWidget({required this.practice});

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final lang = context.locale.languageCode;
    final mainSpec = practice.mainSpecialty?.localizedName(lang) ?? '';
    final subSpecs = practice.subSpecialties
        .map((e) => e.localizedName(lang))
        .where((s) => s.isNotEmpty)
        .toList();
    final clinic = practice.clinic;

    return RefreshIndicator(
      color: theme.primaryColor,
      onRefresh: () => context.read<DoctorProfileViewModel>().refreshPractice(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // Online Toggle Card
          // Container(
          //   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          //   decoration: BoxDecoration(
          //     color: theme.whiteColor,
          //     borderRadius: BorderRadius.circular(20),
          //     border: Border.all(
          //       color: theme.textColor100.withValues(alpha: 0.4),
          //     ),
          //     boxShadow: [
          //       BoxShadow(
          //         color: theme.blackColor.withValues(alpha: 0.03),
          //         blurRadius: 8,
          //         offset: const Offset(0, 3),
          //       ),
          //     ],
          //   ),
          //   child: Row(
          //     children: [
          //       Container(
          //         height: 44,
          //         width: 44,
          //         decoration: BoxDecoration(
          //           color: practice.isOnline
          //               ? theme.primaryColor.withValues(alpha: 0.12)
          //               : theme.textColor100.withValues(alpha: 0.3),
          //           shape: BoxShape.circle,
          //         ),
          //         child: Icon(
          //           Icons.sensors,
          //           color: practice.isOnline
          //               ? theme.primaryColor
          //               : theme.textColor300,
          //         ),
          //       ),
          //       const SizedBox(width: 14),
          //       Expanded(
          //         child: Column(
          //           crossAxisAlignment: CrossAxisAlignment.start,
          //           children: [
          //             Text(
          //               'profile.doctor.online'.tr(),
          //               style: theme.medium16.copyWith(
          //                 color: theme.textColor600,
          //               ),
          //             ),
          //             Text(
          //               practice.isOnline
          //                   ? 'profile.doctor.onlineAvailable'.tr()
          //                   : 'profile.doctor.offline'.tr(),
          //               style: theme.regular12.copyWith(
          //                 color: practice.isOnline
          //                     ? theme.primaryColor
          //                     : theme.textColor300,
          //               ),
          //             ),
          //           ],
          //         ),
          //       ),
          //       Switch(
          //         value: practice.isOnline,
          //         activeThumbColor: theme.primaryColor,
          //         onChanged: (val) => context
          //             .read<DoctorProfileViewModel>()
          //             .toggleOnlineStatus(val),
          //       ),
          //     ],
          //   ),
          // ),
          // const SizedBox(height: 16),

          // Specialties Card
          if (mainSpec.isNotEmpty || subSpecs.isNotEmpty) ...[
            _buildSectionCard(
              theme: theme,
              title: 'profile.doctor.specialties'.tr(),
              icon: Icons.medical_services_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (mainSpec.isNotEmpty) ...[
                    Row(
                      children: [
                        Text(
                          '${'profile.doctor.mainSpecialty'.tr()}: ',
                          style: theme.regular14.copyWith(
                            color: theme.textColor300,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            mainSpec,
                            style: theme.regular14.copyWith(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (subSpecs.isNotEmpty) ...[
                    Text(
                      'profile.doctor.subSpecialties'.tr(),
                      style: theme.regular12.copyWith(
                        color: theme.textColor300,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in subSpecs)
                          Chip(
                            label: Text(s),
                            backgroundColor: theme.backgroundColor,
                            labelStyle: theme.regular12.copyWith(
                              color: theme.textColor600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Consultation Fees Card
          _buildSectionCard(
            theme: theme,
            title: 'profile.doctor.consultationFees'.tr(),
            icon: Icons.payments_outlined,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (practice.consultationFee > 0)
                  DoctorProfileFeeChip(
                    label: 'profile.doctor.consultationFee'.tr(),
                    value: _formatFee(practice.consultationFee),
                    icon: Icons.payments_outlined,
                  ),
                if (_hasFee(practice.feeChat))
                  DoctorProfileFeeChip(
                    label: 'profile.doctor.feeChat'.tr(),
                    value: _formatFee(practice.feeChat!),
                    icon: Icons.chat_bubble_outline,
                  ),
                if (_hasFee(practice.feeVoice))
                  DoctorProfileFeeChip(
                    label: 'profile.doctor.feeVoice'.tr(),
                    value: _formatFee(practice.feeVoice!),
                    icon: Icons.call_outlined,
                  ),
                if (_hasFee(practice.feeVideo))
                  DoctorProfileFeeChip(
                    label: 'profile.doctor.feeVideo'.tr(),
                    value: _formatFee(practice.feeVideo!),
                    icon: Icons.videocam_outlined,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Durations Card
          _buildSectionCard(
            theme: theme,
            title: 'profile.doctor.durations'.tr(),
            icon: Icons.schedule_outlined,
            child: Column(
              children: [
                if (practice.durationChat != null && practice.durationChat! > 0)
                  PatientProfileDetailRow(
                    label: 'appointment.chatDuration'.tr(),
                    value: '${practice.durationChat} h',
                  ),
                if (practice.durationVoice != null &&
                    practice.durationVoice! > 0)
                  PatientProfileDetailRow(
                    label: 'appointment.callDuration'.tr(),
                    value: '${practice.durationVoice} min',
                  ),
                if (practice.durationVideo != null &&
                    practice.durationVideo! > 0)
                  PatientProfileDetailRow(
                    label: 'appointment.videoCallDuration'.tr(),
                    value: '${practice.durationVideo} min',
                    showDivider: false,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Clinic Card
          if (clinic != null && clinic.nameAr.trim().isNotEmpty) ...[
            _buildSectionCard(
              theme: theme,
              title: 'profile.doctor.clinic'.tr(),
              icon: Icons.local_hospital_outlined,
              child: Column(
                children: [
                  PatientProfileDetailRow(
                    label: 'profile.doctor.clinic'.tr(),
                    value: clinic.localizedName(lang),
                  ),
                  if (clinic.addressAr.isNotEmpty)
                    PatientProfileDetailRow(
                      label: 'profile.doctor.clinicAddress'.tr(),
                      value: clinic.addressAr,
                    ),
                  if (clinic.phone != null && clinic.phone!.isNotEmpty)
                    PatientProfileDetailRow(
                      label: 'profile.personal.phone'.tr(),
                      value: clinic.phone!,
                      showDivider: false,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  bool _hasFee(double? val) => val != null && val > 0;

  String _formatFee(double val) {
    final s = val == val.roundToDouble() ? val.toInt().toString() : '$val';
    return '$s ${'common.currency'.tr()}';
  }

  Widget _buildSectionCard({
    required dynamic theme,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.whiteColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.textColor100.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: theme.blackColor.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: theme.primaryColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.regular14.copyWith(
                  color: theme.textColor600,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          child,
        ],
      ),
    );
  }
}
