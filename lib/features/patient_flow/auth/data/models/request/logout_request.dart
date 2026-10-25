import 'package:json_annotation/json_annotation.dart';

part 'logout_request.g.dart';

@JsonSerializable(explicitToJson: true)
class PatientLogoutRequest {
  @JsonKey(name: 'refreshToken')
  final String? refreshToken;

  const PatientLogoutRequest({this.refreshToken});

  factory PatientLogoutRequest.fromJson(Map<String, dynamic> json) =>
      _$PatientLogoutRequestFromJson(json);

  Map<String, dynamic> toJson() => _$PatientLogoutRequestToJson(this);
}
