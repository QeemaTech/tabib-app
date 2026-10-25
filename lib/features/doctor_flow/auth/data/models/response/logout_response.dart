import 'package:json_annotation/json_annotation.dart';

part 'logout_response.g.dart';

@JsonSerializable(explicitToJson: true)
class DoctorLogoutResponse {
  @JsonKey(name: 'refreshToken')
  final String? refreshToken;

  const DoctorLogoutResponse({this.refreshToken});

  factory DoctorLogoutResponse.fromJson(Map<String, dynamic> json) =>
      _$DoctorLogoutResponseFromJson(json);

  Map<String, dynamic> toJson() => _$DoctorLogoutResponseToJson(this);
}
