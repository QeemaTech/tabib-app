import 'package:json_annotation/json_annotation.dart';

part 'update_doctor_personal_request.g.dart';

@JsonSerializable()
class UpdateDoctorPersonalRequest {
  @JsonKey(name: 'fullNameAr')
  final String fullNameAr;
  @JsonKey(name: 'fullNameEn')
  final String fullNameEn;
  @JsonKey(name: 'bioAr')
  final String bioAr;
  @JsonKey(name: 'bioEn')
  final String bioEn;
  @JsonKey(name: 'experienceYears')
  final int experienceYears;
  @JsonKey(name: 'professionalTitle')
  final String professionalTitle;
  @JsonKey(name: 'email')
  final String email;

  const UpdateDoctorPersonalRequest({
    required this.fullNameAr,
    required this.fullNameEn,
    required this.bioAr,
    required this.bioEn,
    required this.experienceYears,
    required this.professionalTitle,
    required this.email,
  });

  factory UpdateDoctorPersonalRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateDoctorPersonalRequestFromJson(json);

  Map<String, dynamic> toJson() => _$UpdateDoctorPersonalRequestToJson(this);
}
