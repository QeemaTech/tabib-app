import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:tabib_app/core/constant/assets_manager.dart';
import 'package:tabib_app/core/extension/app_extension.dart';
import 'package:tabib_app/core/utilities/custom_image_view.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/doctor_profile_status_pill.dart';

class DoctorProfileHeaderCard extends StatelessWidget {
  final DoctorProfileEntity profile;
  final VoidCallback? onPickAvatar;
  final bool isAvatarUploading;

  const DoctorProfileHeaderCard({
    super.key,
    required this.profile,
    this.onPickAvatar,
    this.isAvatarUploading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final lang = context.locale.languageCode;
    final name = profile.localizedName(lang);
    final title = profile.localizedTitle(lang);
    final status = profile.verificationStatus.trim();
    final years = profile.experienceYears;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: theme.whiteColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.textColor100.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: theme.blackColor.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: isAvatarUploading ? null : onPickAvatar,
            borderRadius: BorderRadius.circular(48),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: AlignmentDirectional.bottomEnd,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: theme.whiteColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: theme.blackColor.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomImageView(
                        imagePath: profile.hasAvatar
                            ? profile.avatarUrl
                            : AssetsManager.doctor,
                        height: 92,
                        width: 92,
                        fit: BoxFit.cover,
                        radius: BorderRadius.circular(46),
                      ),
                      if (isAvatarUploading)
                        Container(
                          height: 92,
                          width: 92,
                          decoration: BoxDecoration(
                            color: theme.blackColor.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: theme.whiteColor,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (onPickAvatar != null && !isAvatarUploading)
                  Container(
                    height: 28,
                    width: 28,
                    decoration: BoxDecoration(
                      color: theme.primaryColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.whiteColor, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: theme.blackColor.withValues(alpha: 0.15),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.camera_alt,
                      size: 15,
                      color: theme.whiteColor,
                    ),
                  ),
              ],
            ),
          ),
          if (onPickAvatar != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: isAvatarUploading ? null : onPickAvatar,
              child: Text(
                'profile.doctor.changePhoto'.tr(),
                style: theme.regular12.copyWith(color: theme.primaryColor),
              ),
            ),
          ] else
            const SizedBox(height: 16),
          Text(
            name.isEmpty ? '-' : name,
            textAlign: TextAlign.center,
            style: theme.bold18.copyWith(color: theme.textColor600),
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.regular14.copyWith(
                color: theme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          if (years > 0) ...[
            const SizedBox(height: 4),
            Text(
              '$years ${'profile.years'.tr()}',
              textAlign: TextAlign.center,
              style: theme.regular12.copyWith(color: theme.textColor300),
            ),
          ],
          if (status.isNotEmpty) ...[
            const SizedBox(height: 12),
            DoctorProfileStatusPill(status: status),
          ],
        ],
      ),
    );
  }
}
