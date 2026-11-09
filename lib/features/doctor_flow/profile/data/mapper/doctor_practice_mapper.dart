import 'package:tabib_app/features/doctor_flow/profile/data/models/response/doctor_practice_response.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_practice_entity.dart';

extension DoctorPracticeResponseMapper on DoctorPracticeResponse {
  DoctorPracticeEntity toEntity() {
    final d = data;
    return DoctorPracticeEntity(
      mainSpecialtyId: d?.mainSpecialtyId ?? '',
      subSpecialtyIds: d?.subSpecialtyIds ?? const [],
      mainSpecialty: d?.mainSpecialty?.toEntity(),
      subSpecialties:
          d?.subSpecialties?.map((e) => e.toEntity()).toList() ?? const [],
      specialties:
          d?.specialties?.map((e) => e.toEntity()).toList() ?? const [],
      consultationFee: d?.consultationFee?.toDouble() ?? 0,
      followUpFee: d?.followUpFee?.toDouble(),
      platformFollowUpFee: d?.platformFollowUpFee?.toDouble(),
      effectiveFollowUpFee: d?.effectiveFollowUpFee?.toDouble(),
      minConsultationFee: d?.minConsultationFee?.toDouble(),
      feeChat: d?.feeChat?.toDouble(),
      feeVoice: d?.feeVoice?.toDouble(),
      feeVideo: d?.feeVideo?.toDouble(),
      durationChat: d?.durationChat,
      durationVoice: d?.durationVoice,
      durationVideo: d?.durationVideo,
      durationCallMinutes: d?.durationCallMinutes,
      clinic: d?.clinic?.toEntity(),
      isOnline: d?.isOnline ?? false,
      ratingAvg: d?.ratingAvg?.toDouble() ?? 0,
      ratingCount: d?.ratingCount ?? 0,
    );
  }
}

extension DoctorPracticeSpecialtyItemResponseMapper
    on DoctorPracticeSpecialtyItemResponse {
  DoctorPracticeSpecialtyItemEntity toEntity() {
    return DoctorPracticeSpecialtyItemEntity(
      id: id ?? '',
      nameAr: nameAr ?? '',
      nameEn: nameEn ?? '',
      iconUrl: iconUrl,
      isPrimary: isPrimary ?? false,
      parentId: parentId,
      displayOrder: displayOrder,
    );
  }
}

extension DoctorPracticeClinicResponseMapper on DoctorPracticeClinicResponse {
  DoctorPracticeClinicEntity toEntity() {
    return DoctorPracticeClinicEntity(
      id: id ?? '',
      nameAr: nameAr ?? '',
      nameEn: nameEn ?? '',
      addressAr: addressAr ?? '',
      lat: lat?.toDouble(),
      lng: lng?.toDouble(),
      phone: phone,
      cityNameAr: city?.nameAr,
      cityNameEn: city?.nameEn,
    );
  }
}
