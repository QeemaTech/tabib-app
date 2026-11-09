import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:tabib_app/core/app_services/image_picker_services.dart';
import 'package:tabib_app/core/di/di.dart';
import 'package:tabib_app/core/extension/app_extension.dart';
import 'package:tabib_app/core/utilities/custom_toast.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_state.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_view_model.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doctor_personal_details_card.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doctor_personal_info_edit_form.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doctor_profile_header_card.dart';

class DoctorPersonalInfoView extends StatelessWidget {
  const DoctorPersonalInfoView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<DoctorProfileViewModel>()..loadProfile(),
      child: const _DoctorPersonalInfoBody(),
    );
  }
}

class _DoctorPersonalInfoBody extends StatefulWidget {
  const _DoctorPersonalInfoBody();

  @override
  State<_DoctorPersonalInfoBody> createState() =>
      _DoctorPersonalInfoBodyState();
}

class _DoctorPersonalInfoBodyState extends State<_DoctorPersonalInfoBody> {
  bool _isEditing = false;

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return MultiBlocListener(
      listeners: [
        BlocListener<DoctorProfileViewModel, DoctorProfileState>(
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
        ),
        BlocListener<DoctorProfileViewModel, DoctorProfileState>(
          listenWhen: (previous, current) =>
              previous.updatePersonalState != current.updatePersonalState,
          listener: (context, state) {
            final updateState = state.updatePersonalState;
            if (updateState.isLoaded) {
              CustomToast.success(
                context,
                'profile.doctor.updateSuccess'.tr(),
              );
              context.read<DoctorProfileViewModel>().resetUpdatePersonalState();
              setState(() => _isEditing = false);
            } else if (updateState.isError) {
              CustomToast.error(
                context,
                updateState.errorMessage ?? 'errors.unknown'.tr(),
              );
              context.read<DoctorProfileViewModel>().resetUpdatePersonalState();
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: theme.backgroundColor,
        appBar: AppBar(
          backgroundColor: theme.whiteColor,
          elevation: 0,
          centerTitle: true,
          title: Text(
            _isEditing
                ? 'profile.personal.editTitle'.tr()
                : 'profile.personalInfo'.tr(),
            style: theme.bold18.copyWith(color: theme.textColor600),
          ),
          actions: [
            if (!_isEditing)
              BlocBuilder<DoctorProfileViewModel, DoctorProfileState>(
                buildWhen: (previous, current) =>
                    previous.profileState != current.profileState,
                builder: (context, state) {
                  if (!state.profileState.isLoaded) {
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
              previous.profileState != current.profileState,
          builder: (context, state) {
            final profileState = state.profileState;
            if (profileState.isLoading || profileState.isInitial) {
              return const _DoctorPersonalInfoLoadingWidget();
            }
            if (profileState.isError) {
              return _DoctorPersonalInfoErrorWidget(
                message: profileState.errorMessage ?? '',
              );
            }
            final profile = profileState.data!;
            if (_isEditing) {
              return DoctorPersonalInfoEditForm(
                profile: profile,
                onCancel: () => setState(() => _isEditing = false),
              );
            }
            return _DoctorPersonalInfoSuccessWidget(profile: profile);
          },
        ),
      ),
    );
  }
}

class _DoctorPersonalInfoLoadingWidget extends StatelessWidget {
  const _DoctorPersonalInfoLoadingWidget();

  @override
  Widget build(BuildContext context) {
    const placeholder = DoctorProfileEntity(
      id: '',
      fullNameAr: 'Doctor Name',
      fullNameEn: 'Doctor Name',
      avatarUrl: '',
      bioAr: 'Bio placeholder text',
      bioEn: '',
      experienceYears: 10,
      professionalTitle: 'CONSULTANT',
      professionalTitleAr: 'Consultant',
      consultationFee: 200,
      verificationStatus: 'PENDING',
      isOnline: false,
      ratingAvg: 4.5,
      ratingCount: 10,
      phone: '00000000',
      email: '',
      subSpecialties: [],
      specialties: [],
      documents: [],
    );
    return const Skeletonizer(
      enabled: true,
      child: _DoctorPersonalInfoSuccessWidget(profile: placeholder),
    );
  }
}

class _DoctorPersonalInfoErrorWidget extends StatelessWidget {
  final String message;

  const _DoctorPersonalInfoErrorWidget({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    return RefreshIndicator(
      color: theme.primaryColor,
      onRefresh: () => context.read<DoctorProfileViewModel>().refreshProfile(),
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
                        context.read<DoctorProfileViewModel>().retry(),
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

class _DoctorPersonalInfoSuccessWidget extends StatelessWidget {
  final DoctorProfileEntity profile;

  const _DoctorPersonalInfoSuccessWidget({required this.profile});

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final isAvatarUploading = context.select<DoctorProfileViewModel, bool>(
      (vm) => vm.state.avatarState.isLoading,
    );

    return RefreshIndicator(
      color: theme.primaryColor,
      onRefresh: () => context.read<DoctorProfileViewModel>().refreshProfile(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          DoctorProfileHeaderCard(
            profile: profile,
            isAvatarUploading: isAvatarUploading,
            onPickAvatar: () async {
              final file = await getIt<ImagePickerServices>().pickImage();
              if (!context.mounted || file == null) return;
              context.read<DoctorProfileViewModel>().updateAvatar(file.path);
            },
          ),
          const SizedBox(height: 16),
          DoctorPersonalDetailsCard(profile: profile),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
