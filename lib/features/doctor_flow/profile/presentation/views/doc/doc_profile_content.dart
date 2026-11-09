import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tabib_app/core/app_services/image_picker_services.dart';
import 'package:tabib_app/core/app_services/sokect_io_service.dart';
import 'package:tabib_app/core/cache_helper/app_local_storage.dart';
import 'package:tabib_app/core/cache_helper/cached_user_role.dart';
import 'package:tabib_app/core/di/di.dart';
import 'package:tabib_app/core/extension/app_extension.dart';
import 'package:tabib_app/core/routes/routes.dart';
import 'package:tabib_app/core/utilities/custom_toast.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_state.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_view_model.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doc_profile_header.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doc_profile_stats_row.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doctor_profile_summary_card.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/profile_language_section.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/profile_menu_item.dart';

class DocProfileContent extends StatelessWidget {
  const DocProfileContent({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return BlocListener<DoctorProfileViewModel, DoctorProfileState>(
      listenWhen: (previous, current) =>
          previous.avatarState != current.avatarState,
      listener: (context, state) {
        final avatarState = state.avatarState;
        if (avatarState.isLoaded) {
          CustomToast.success(context, 'profile.doctor.avatarSuccess'.tr());
          context.read<DoctorProfileViewModel>().resetAvatarState();
        } else if (avatarState.isError) {
          CustomToast.error(
            context,
            avatarState.errorMessage ?? 'errors.unknown'.tr(),
          );
          context.read<DoctorProfileViewModel>().resetAvatarState();
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          BlocBuilder<DoctorProfileViewModel, DoctorProfileState>(
            buildWhen: (previous, current) =>
                previous.profileState != current.profileState ||
                previous.avatarState != current.avatarState,
            builder: (context, state) {
              final profileState = state.profileState;
              final profile = profileState.data;
              return Column(
                children: [
                  DocProfileHeader(
                    profile: profile,
                    isLoading: profileState.isLoading || profileState.isInitial,
                    isAvatarUploading: state.avatarState.isLoading,
                    onPickAvatar: () async {
                      final file =
                          await getIt<ImagePickerServices>().pickImage();
                      if (!context.mounted || file == null) return;
                      context
                          .read<DoctorProfileViewModel>()
                          .updateAvatar(file.path);
                    },
                  ),
                  if (profile != null) ...[
                    const SizedBox(height: 16),
                    DoctorProfileSummaryCard(profile: profile),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          const DocProfileStatsRow(),
          const SizedBox(height: 24),
          Text(
            'profile.doctor.account'.tr(),
            style: theme.bold18.copyWith(color: theme.textColor600),
          ),
          const SizedBox(height: 12),
          ProfileMenuItem(
            title: 'profile.personalInfo'.tr(),
            subtitle: 'profile.doctor.personalInfoSubtitle'.tr(),
            icon: Icons.person_outline,
            onTap: () async {
              await Navigator.of(context).pushNamed(
                AppRoutes.doctorPersonalInfoView,
              );
              if (context.mounted) {
                context.read<DoctorProfileViewModel>().refreshProfile();
              }
            },
          ),
          const SizedBox(height: 12),
          ProfileMenuItem(
            title: 'profile.doctor.practiceSettings'.tr(),
            subtitle: 'profile.doctor.practiceSettingsSubtitle'.tr(),
            icon: Icons.medical_services_outlined,
            onTap: () async {
              await Navigator.of(context).pushNamed(
                AppRoutes.doctorPracticeView,
              );
              if (context.mounted) {
                context.read<DoctorProfileViewModel>().refreshProfile();
              }
            },
          ),
          const SizedBox(height: 12),
          const ProfileLanguageSection(),
          const SizedBox(height: 12),
          ProfileMenuItem(
            title: 'profile.logout'.tr(),
            icon: Icons.logout,
            showTrailing: false,
            onTap: () async {
              final error =
                  await context.read<DoctorProfileViewModel>().logout();
              if (!context.mounted) return;
              if (error != null) {
                CustomToast.error(context, error);
                return;
              }
              await AppLocalStorage.clearAllSecuredData();
              SocketIoService.close();
              CachedUserRole.uiRole = 'user';
              if (!context.mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.roleView,
                (route) => false,
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
