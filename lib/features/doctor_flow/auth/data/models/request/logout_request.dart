import 'package:json_annotation/json_annotation.dart';

part 'logout_request.g.dart';

@JsonSerializable(explicitToJson: true)
class DoctorLogoutRequest {
  @JsonKey(name: 'refreshToken')
  final String? refreshToken;

  const DoctorLogoutRequest({this.refreshToken});

  factory DoctorLogoutRequest.fromJson(Map<String, dynamic> json) =>
      _$DoctorLogoutRequestFromJson(json);

  Map<String, dynamic> toJson() => _$DoctorLogoutRequestToJson(this);
}
