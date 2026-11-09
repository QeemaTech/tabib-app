import 'package:injectable/injectable.dart';
import 'package:tabib_app/core/error_handling/result.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/data_source/doctor_profile_data_source.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/mapper/doctor_practice_mapper.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/mapper/doctor_profile_mapper.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_personal_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_practice_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/response/doctor_practice_response.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/response/doctor_profile_response.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_practice_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/repo/doctor_profile_repo.dart';

@LazySingleton(as: DoctorProfileRepo)
class DoctorProfileRepoImpl implements DoctorProfileRepo {
  final DoctorProfileDataSource dataSource;

  DoctorProfileRepoImpl(this.dataSource);

  @override
  Future<Result<DoctorProfileEntity>> getDoctorProfile() async {
    final response = await dataSource.getDoctorProfile();
    return _mapProfileResponse(response);
  }

  @override
  Future<Result<DoctorProfileEntity>> uploadAvatar(String filePath) async {
    final response = await dataSource.uploadAvatar(filePath);
    return _mapProfileResponse(response);
  }

  @override
  Future<Result<DoctorProfileEntity>> updateDoctorPersonalProfile({
    required String fullNameAr,
    required String fullNameEn,
    required String bioAr,
    required String bioEn,
    required int experienceYears,
    required String professionalTitle,
    required String email,
  }) async {
    final response = await dataSource.updateDoctorPersonalProfile(
      UpdateDoctorPersonalRequest(
        fullNameAr: fullNameAr,
        fullNameEn: fullNameEn,
        bioAr: bioAr,
        bioEn: bioEn,
        experienceYears: experienceYears,
        professionalTitle: professionalTitle,
        email: email,
      ),
    );
    return _mapProfileResponse(response);
  }

  @override
  Future<Result<DoctorPracticeEntity>> getDoctorPractice() async {
    final response = await dataSource.getDoctorPractice();
    return _mapPracticeResponse(response);
  }

  @override
  Future<Result<DoctorPracticeEntity>> updateDoctorPractice(
    UpdateDoctorPracticeRequest request,
  ) async {
    final response = await dataSource.updateDoctorPractice(request);
    return _mapPracticeResponse(response);
  }

  Result<DoctorProfileEntity> _mapProfileResponse(
    Result<DoctorProfileResponse> response,
  ) {
    switch (response) {
      case Success<DoctorProfileResponse>():
        final data = response.data.data;
        if (data == null) {
          return const Failure('Invalid profile response');
        }
        return Success(response.data.toEntity());
      case Failure<DoctorProfileResponse>():
        return Failure(response.errorMessage);
    }
  }

  Result<DoctorPracticeEntity> _mapPracticeResponse(
    Result<DoctorPracticeResponse> response,
  ) {
    switch (response) {
      case Success<DoctorPracticeResponse>():
        final data = response.data.data;
        if (data == null) {
          return const Failure('Invalid practice response');
        }
        return Success(response.data.toEntity());
      case Failure<DoctorPracticeResponse>():
        return Failure(response.errorMessage);
    }
  }
}
