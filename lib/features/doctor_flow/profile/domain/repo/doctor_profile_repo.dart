import 'package:tabib_app/core/error_handling/result.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_practice_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_practice_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';

abstract interface class DoctorProfileRepo {
  Future<Result<DoctorProfileEntity>> getDoctorProfile();
  Future<Result<DoctorProfileEntity>> uploadAvatar(String filePath);
  Future<Result<DoctorProfileEntity>> updateDoctorPersonalProfile({
    required String fullNameAr,
    required String fullNameEn,
    required String bioAr,
    required String bioEn,
    required int experienceYears,
    required String professionalTitle,
    required String email,
  });
  Future<Result<DoctorPracticeEntity>> getDoctorPractice();
  Future<Result<DoctorPracticeEntity>> updateDoctorPractice(
    UpdateDoctorPracticeRequest request,
  );
}
