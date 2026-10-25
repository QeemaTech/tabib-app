import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:tabib_app/core/constant/assets_manager.dart';
import 'package:tabib_app/core/extension/app_extension.dart';
import 'package:tabib_app/core/utilities/custom_image_view.dart';

class PatientProfileAvatarPicker extends StatelessWidget {
  final String avatarUrl;
  final String? localPath;
  final VoidCallback onPick;

  const PatientProfileAvatarPicker({
    super.key,
    required this.avatarUrl,
    required this.localPath,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final hasLocalFile = localPath != null && localPath!.trim().isNotEmpty;

    return Column(
      children: [
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(44),
          child: Stack(
            alignment: AlignmentDirectional.bottomEnd,
            children: [
              if (hasLocalFile)
                ClipRRect(
                  borderRadius: BorderRadius.circular(44),
                  child: Image.file(
                    File(localPath!),
                    height: 88,
                    width: 88,
                    fit: BoxFit.cover,
                  ),
                )
              else
                CustomImageView(
                  imagePath: avatarUrl.trim().isNotEmpty
                      ? avatarUrl
                      : AssetsManager.user,
                  height: 88,
                  width: 88,
                  fit: BoxFit.cover,
                  radius: BorderRadius.circular(44),
                ),
              Container(
                height: 28,
                width: 28,
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.whiteColor, width: 2),
                ),
                child: Icon(
                  Icons.photo_camera_outlined,
                  size: 16,
                  color: theme.whiteColor,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onPick,
          child: Text(
            'profile.personal.changePhoto'.tr(),
            style: theme.regular14.copyWith(color: theme.primaryColor),
          ),
        ),
      ],
    );
  }
}
