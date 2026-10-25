import 'package:json_annotation/json_annotation.dart';

part 'logout_response.g.dart';

@JsonSerializable(explicitToJson: true)
class PatientLogoutResponse {
  @JsonKey(name: 'refreshToken')
  final String? refreshToken;

  const PatientLogoutResponse({this.refreshToken});

  factory PatientLogoutResponse.fromJson(Map<String, dynamic> json) =>
      _$PatientLogoutResponseFromJson(json);

  Map<String, dynamic> toJson() => _$PatientLogoutResponseToJson(this);
}
