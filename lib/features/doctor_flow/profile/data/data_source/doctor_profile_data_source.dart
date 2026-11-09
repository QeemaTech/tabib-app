import 'package:tabib_app/core/error_handling/result.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_personal_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_practice_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/response/doctor_practice_response.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/response/doctor_profile_response.dart';

abstract interface class DoctorProfileDataSource {
  Future<Result<DoctorProfileResponse>> getDoctorProfile();
  Future<Result<DoctorProfileResponse>> uploadAvatar(String filePath);
  Future<Result<DoctorProfileResponse>> updateDoctorPersonalProfile(
    UpdateDoctorPersonalRequest request,
  );
  Future<Result<DoctorPracticeResponse>> getDoctorPractice();
  Future<Result<DoctorPracticeResponse>> updateDoctorPractice(
    UpdateDoctorPracticeRequest request,
  );
}
