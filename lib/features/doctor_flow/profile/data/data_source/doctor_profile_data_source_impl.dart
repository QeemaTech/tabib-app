import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:tabib_app/core/api/api_client.dart';
import 'package:tabib_app/core/error_handling/execute_api.dart';
import 'package:tabib_app/core/error_handling/result.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/data_source/doctor_profile_data_source.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_personal_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_practice_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/response/doctor_practice_response.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/response/doctor_profile_response.dart';

@LazySingleton(as: DoctorProfileDataSource)
class DoctorProfileDataSourceImpl implements DoctorProfileDataSource {
  final ApiClient apiClient;

  DoctorProfileDataSourceImpl(this.apiClient);

  @override
  Future<Result<DoctorProfileResponse>> getDoctorProfile() {
    return executeApi(() => apiClient.getDoctorProfile());
  }

  @override
  Future<Result<DoctorProfileResponse>> uploadAvatar(String filePath) {
    return executeApi(() async {
      final avatar = await MultipartFile.fromFile(filePath);
      return apiClient.updateDoctorProfileAvatar(avatar: avatar);
    });
  }

  @override
  Future<Result<DoctorProfileResponse>> updateDoctorPersonalProfile(
    UpdateDoctorPersonalRequest request,
  ) {
    return executeApi(() => apiClient.updateDoctorPersonalProfile(request));
  }

  @override
  Future<Result<DoctorPracticeResponse>> getDoctorPractice() {
    return executeApi(() => apiClient.getDoctorPractice());
  }

  @override
  Future<Result<DoctorPracticeResponse>> updateDoctorPractice(
    UpdateDoctorPracticeRequest request,
  ) {
    return executeApi(() => apiClient.updateDoctorPractice(request));
  }
}
