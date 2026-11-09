import 'package:json_annotation/json_annotation.dart';

part 'update_doctor_practice_request.g.dart';

@JsonSerializable(includeIfNull: false)
class UpdateDoctorPracticeRequest {
  @JsonKey(name: 'mainSpecialtyId')
  final String? mainSpecialtyId;
  @JsonKey(name: 'subSpecialtyIds')
  final List<String>? subSpecialtyIds;
  @JsonKey(name: 'consultationFee')
  final num? consultationFee;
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
  @JsonKey(name: 'isOnline')
  final bool? isOnline;

  const UpdateDoctorPracticeRequest({
    this.mainSpecialtyId,
    this.subSpecialtyIds,
    this.consultationFee,
    this.feeChat,
    this.feeVoice,
    this.feeVideo,
    this.durationChat,
    this.durationVoice,
    this.durationVideo,
    this.durationCallMinutes,
    this.isOnline,
  });

  factory UpdateDoctorPracticeRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateDoctorPracticeRequestFromJson(json);

  Map<String, dynamic> toJson() => _$UpdateDoctorPracticeRequestToJson(this);
}
