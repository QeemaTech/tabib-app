import 'package:json_annotation/json_annotation.dart';

part 'doctor_practice_response.g.dart';

@JsonSerializable()
class DoctorPracticeResponse {
  @JsonKey(name: 'success')
  final bool? success;
  @JsonKey(name: 'data')
  final DoctorPracticeDataResponse? data;

  const DoctorPracticeResponse({this.success, this.data});

  factory DoctorPracticeResponse.fromJson(Map<String, dynamic> json) =>
      _$DoctorPracticeResponseFromJson(json);

  Map<String, dynamic> toJson() => _$DoctorPracticeResponseToJson(this);
}

@JsonSerializable()
class DoctorPracticeDataResponse {
  @JsonKey(name: 'mainSpecialtyId')
  final String? mainSpecialtyId;
  @JsonKey(name: 'subSpecialtyIds')
  final List<String>? subSpecialtyIds;
  @JsonKey(name: 'mainSpecialty')
  final DoctorPracticeSpecialtyItemResponse? mainSpecialty;
  @JsonKey(name: 'subSpecialties')
  final List<DoctorPracticeSpecialtyItemResponse>? subSpecialties;
  @JsonKey(name: 'specialties')
  final List<DoctorPracticeSpecialtyItemResponse>? specialties;
  @JsonKey(name: 'consultationFee')
  final num? consultationFee;
  @JsonKey(name: 'followUpFee')
  final num? followUpFee;
  @JsonKey(name: 'platformFollowUpFee')
  final num? platformFollowUpFee;
  @JsonKey(name: 'effectiveFollowUpFee')
  final num? effectiveFollowUpFee;
  @JsonKey(name: 'minConsultationFee')
  final num? minConsultationFee;
  @JsonKey(name: 'feeChat')
  final num? feeChat;
  @JsonKey(name: 'feeVoice')
  final num? feeVoice;
  @JsonKey(name: 'feeVideo')
  final num? feeVideo;
  @JsonKey(name: 'durationChat')
  final int? durationChat;
  @JsonKey(name: 'durationVoice')
  final int? durationVoice;
  @JsonKey(name: 'durationVideo')
  final int? durationVideo;
  @JsonKey(name: 'durationCallMinutes')
  final int? durationCallMinutes;
  @JsonKey(name: 'clinic')
  final DoctorPracticeClinicResponse? clinic;
  @JsonKey(name: 'isOnline')
  final bool? isOnline;
  @JsonKey(name: 'ratingAvg')
  final num? ratingAvg;
  @JsonKey(name: 'ratingCount')
  final int? ratingCount;

  const DoctorPracticeDataResponse({
    this.mainSpecialtyId,
    this.subSpecialtyIds,
    this.mainSpecialty,
    this.subSpecialties,
    this.specialties,
    this.consultationFee,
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
    this.isOnline,
    this.ratingAvg,
    this.ratingCount,
  });

  factory DoctorPracticeDataResponse.fromJson(Map<String, dynamic> json) =>
      _$DoctorPracticeDataResponseFromJson(json);

  Map<String, dynamic> toJson() => _$DoctorPracticeDataResponseToJson(this);
}

@JsonSerializable()
class DoctorPracticeSpecialtyItemResponse {
  @JsonKey(name: 'id')
  final String? id;
  @JsonKey(name: 'nameAr')
  final String? nameAr;
  @JsonKey(name: 'nameEn')
  final String? nameEn;
  @JsonKey(name: 'iconUrl')
  final String? iconUrl;
  @JsonKey(name: 'isPrimary')
  final bool? isPrimary;
  @JsonKey(name: 'parentId')
  final String? parentId;
  @JsonKey(name: 'displayOrder')
  final int? displayOrder;

  const DoctorPracticeSpecialtyItemResponse({
    this.id,
    this.nameAr,
    this.nameEn,
    this.iconUrl,
    this.isPrimary,
    this.parentId,
    this.displayOrder,
  });

  factory DoctorPracticeSpecialtyItemResponse.fromJson(
    Map<String, dynamic> json,
  ) =>
      _$DoctorPracticeSpecialtyItemResponseFromJson(json);

  Map<String, dynamic> toJson() =>
      _$DoctorPracticeSpecialtyItemResponseToJson(this);
}

@JsonSerializable()
class DoctorPracticeClinicResponse {
  @JsonKey(name: 'id')
  final String? id;
  @JsonKey(name: 'nameAr')
  final String? nameAr;
  @JsonKey(name: 'nameEn')
  final String? nameEn;
  @JsonKey(name: 'addressAr')
  final String? addressAr;
  @JsonKey(name: 'lat')
  final num? lat;
  @JsonKey(name: 'lng')
  final num? lng;
  @JsonKey(name: 'phone')
  final String? phone;
  @JsonKey(name: 'city')
  final DoctorPracticeCityResponse? city;

  const DoctorPracticeClinicResponse({
    this.id,
    this.nameAr,
    this.nameEn,
    this.addressAr,
    this.lat,
    this.lng,
    this.phone,
    this.city,
  });

  factory DoctorPracticeClinicResponse.fromJson(Map<String, dynamic> json) =>
      _$DoctorPracticeClinicResponseFromJson(json);

  Map<String, dynamic> toJson() => _$DoctorPracticeClinicResponseToJson(this);
}

@JsonSerializable()
class DoctorPracticeCityResponse {
  @JsonKey(name: 'id')
  final String? id;
  @JsonKey(name: 'nameAr')
  final String? nameAr;
  @JsonKey(name: 'nameEn')
  final String? nameEn;

  const DoctorPracticeCityResponse({this.id, this.nameAr, this.nameEn});

  factory DoctorPracticeCityResponse.fromJson(Map<String, dynamic> json) =>
      _$DoctorPracticeCityResponseFromJson(json);

  Map<String, dynamic> toJson() => _$DoctorPracticeCityResponseToJson(this);
}
