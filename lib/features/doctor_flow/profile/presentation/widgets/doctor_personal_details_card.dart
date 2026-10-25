import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:tabib_app/core/extension/app_extension.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/widgets/patient_profile_detail_row.dart';

class DoctorPersonalDetailsCard extends StatelessWidget {
  final DoctorProfileEntity profile;

  const DoctorPersonalDetailsCard({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final lang = context.locale.languageCode;
    final rejection = profile.rejectionReason?.trim() ?? '';

    return Column(
      children: [
        // Contact Information Card
        _buildCard(
          theme: theme,
          title: 'profile.doctor.contactInfo'.tr(),
          icon: Icons.person_outline,
          children: [
            PatientProfileDetailRow(
              label: 'profile.personal.fullNameAr'.tr(),
              value: profile.fullNameAr,
            ),
            PatientProfileDetailRow(
              label: 'profile.personal.fullNameEn'.tr(),
              value: profile.fullNameEn,
            ),
            PatientProfileDetailRow(
              label: 'profile.personal.phone'.tr(),
              value: profile.phone,
            ),
            PatientProfileDetailRow(
              label: 'profile.personal.email'.tr(),
              value: profile.email,
              showDivider: false,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Professional Credentials Card
        _buildCard(
          theme: theme,
          title: 'profile.doctor.professionalInfo'.tr(),
          icon: Icons.badge_outlined,
          children: [
            PatientProfileDetailRow(
              label: 'profile.doctor.professionalTitle'.tr(),
              value: profile.localizedTitle(lang),
            ),
            PatientProfileDetailRow(
              label: 'profile.doctor.experienceYears'.tr(),
              value: profile.experienceYears > 0
                  ? '${profile.experienceYears} ${'profile.years'.tr()}'
                  : '',
            ),
            PatientProfileDetailRow(
              label: 'profile.doctor.verificationStatus'.tr(),
              value: _verificationLabel(profile.verificationStatus),
              showDivider: false,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Biography Card
        if (profile.bioAr.trim().isNotEmpty ||
            profile.bioEn.trim().isNotEmpty) ...[
          _buildCard(
            theme: theme,
            title: 'profile.doctor.bio'.tr(),
            icon: Icons.description_outlined,
            children: [
              if (profile.bioAr.trim().isNotEmpty)
                PatientProfileDetailRow(
                  label: 'profile.doctor.bioAr'.tr(),
                  value: profile.bioAr.trim(),
                  showDivider: profile.bioEn.trim().isNotEmpty,
                ),
              if (profile.bioEn.trim().isNotEmpty)
                PatientProfileDetailRow(
                  label: 'profile.doctor.bioEn'.tr(),
                  value: profile.bioEn.trim(),
                  showDivider: false,
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],

        // Rejection Reason Card (if rejected)
        if (rejection.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.textColor600.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: theme.textColor600.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 22, color: theme.textColor600),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'profile.doctor.rejectionReason'.tr(),
                        style: theme.regular14.copyWith(
                          color: theme.textColor600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rejection,
                        style:
                            theme.regular14.copyWith(color: theme.textColor300),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCard({
    required dynamic theme,
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(icon, size: 18, color: theme.primaryColor),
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
          ),
          const Divider(height: 12),
          ...children,
        ],
      ),
    );
  }

  String _verificationLabel(String status) {
    switch (status.toUpperCase()) {
      case 'VERIFIED':
      case 'APPROVED':
        return 'profile.doctor.statusVerified'.tr();
      case 'REJECTED':
        return 'profile.doctor.statusRejected'.tr();
      case 'PENDING':
        return 'profile.doctor.statusPending'.tr();
      default:
        return status;
    }
  }
}
