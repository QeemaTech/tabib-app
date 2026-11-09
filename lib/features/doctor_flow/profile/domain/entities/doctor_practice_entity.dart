import 'package:equatable/equatable.dart';

class DoctorPracticeSpecialtyItemEntity extends Equatable {
  final String id;
  final String nameAr;
  final String nameEn;
  final String? iconUrl;
  final bool isPrimary;
  final String? parentId;
  final int? displayOrder;

  const DoctorPracticeSpecialtyItemEntity({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.iconUrl,
    required this.isPrimary,
    this.parentId,
    this.displayOrder,
  });

  String localizedName(String languageCode) {
    if (languageCode.startsWith('ar') && nameAr.isNotEmpty) return nameAr;
    if (nameEn.isNotEmpty) return nameEn;
    return nameAr;
  }

  @override
  List<Object?> get props => [id, nameAr, nameEn, iconUrl, isPrimary, parentId, displayOrder];
}

class DoctorPracticeClinicEntity extends Equatable {
  final String id;
  final String nameAr;
  final String nameEn;
  final String addressAr;
  final double? lat;
  final double? lng;
  final String? phone;
  final String? cityNameAr;
  final String? cityNameEn;

  const DoctorPracticeClinicEntity({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.addressAr,
    this.lat,
    this.lng,
    this.phone,
    this.cityNameAr,
    this.cityNameEn,
  });

  String localizedName(String languageCode) {
    if (languageCode.startsWith('ar') && nameAr.isNotEmpty) return nameAr;
    if (nameEn.isNotEmpty) return nameEn;
    return nameAr;
  }

  @override
  List<Object?> get props => [id, nameAr, nameEn, addressAr, lat, lng, phone, cityNameAr, cityNameEn];
}

class DoctorPracticeEntity extends Equatable {
  final String mainSpecialtyId;
  final List<String> subSpecialtyIds;
  final DoctorPracticeSpecialtyItemEntity? mainSpecialty;
  final List<DoctorPracticeSpecialtyItemEntity> subSpecialties;
  final List<DoctorPracticeSpecialtyItemEntity> specialties;
  final double consultationFee;
  final double? followUpFee;
  final double? platformFollowUpFee;
  final double? effectiveFollowUpFee;
  final double? minConsultationFee;
  final double? feeChat;
  final double? feeVoice;
  final double? feeVideo;
  final int? durationChat;
  final int? durationVoice;
  final int? durationVideo;
  final int? durationCallMinutes;
  final DoctorPracticeClinicEntity? clinic;
  final bool isOnline;
  final double ratingAvg;
  final int ratingCount;

  const DoctorPracticeEntity({
    required this.mainSpecialtyId,
    required this.subSpecialtyIds,
    this.mainSpecialty,
    required this.subSpecialties,
    required this.specialties,
    required this.consultationFee,
    this.followUpFee,
    this.platformFollowUpFee,
    this.effectiveFollowUpFee,
    this.minConsultationFee,
    this.feeChat,
    this.feeVoice,
    this.feeVideo,
    this.durationChat,
    this.durationVoice,
    this.durationVideo,
    this.durationCallMinutes,
    this.clinic,
    required this.isOnline,
    required this.ratingAvg,
    required this.ratingCount,
  });

  DoctorPracticeEntity copyWith({
    String? mainSpecialtyId,
    List<String>? subSpecialtyIds,
    DoctorPracticeSpecialtyItemEntity? mainSpecialty,
    List<DoctorPracticeSpecialtyItemEntity>? subSpecialties,
    List<DoctorPracticeSpecialtyItemEntity>? specialties,
    double? consultationFee,
    double? followUpFee,
    double? platformFollowUpFee,
    double? effectiveFollowUpFee,
    double? minConsultationFee,
    double? feeChat,
    double? feeVoice,
    double? feeVideo,
    int? durationChat,
    int? durationVoice,
    int? durationVideo,
    int? durationCallMinutes,
    DoctorPracticeClinicEntity? clinic,
    bool? isOnline,
    double? ratingAvg,
    int? ratingCount,
  }) {
    return DoctorPracticeEntity(
      mainSpecialtyId: mainSpecialtyId ?? this.mainSpecialtyId,
      subSpecialtyIds: subSpecialtyIds ?? this.subSpecialtyIds,
      mainSpecialty: mainSpecialty ?? this.mainSpecialty,
      subSpecialties: subSpecialties ?? this.subSpecialties,
      specialties: specialties ?? this.specialties,
      consultationFee: consultationFee ?? this.consultationFee,
      followUpFee: followUpFee ?? this.followUpFee,
      platformFollowUpFee: platformFollowUpFee ?? this.platformFollowUpFee,
      effectiveFollowUpFee: effectiveFollowUpFee ?? this.effectiveFollowUpFee,
      minConsultationFee: minConsultationFee ?? this.minConsultationFee,
      feeChat: feeChat ?? this.feeChat,
      feeVoice: feeVoice ?? this.feeVoice,
      feeVideo: feeVideo ?? this.feeVideo,
      durationChat: durationChat ?? this.durationChat,
      durationVoice: durationVoice ?? this.durationVoice,
      durationVideo: durationVideo ?? this.durationVideo,
      durationCallMinutes: durationCallMinutes ?? this.durationCallMinutes,
      clinic: clinic ?? this.clinic,
      isOnline: isOnline ?? this.isOnline,
      ratingAvg: ratingAvg ?? this.ratingAvg,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }

  @override
  List<Object?> get props => [
        mainSpecialtyId,
        subSpecialtyIds,
        mainSpecialty,
        subSpecialties,
        specialties,
        consultationFee,
        followUpFee,
        platformFollowUpFee,
        effectiveFollowUpFee,
        minConsultationFee,
        feeChat,
        feeVoice,
        feeVideo,
        durationChat,
        durationVoice,
        durationVideo,
        durationCallMinutes,
        clinic,
        isOnline,
        ratingAvg,
        ratingCount,
      ];
}
