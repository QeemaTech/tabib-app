import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:tabib_app/core/app_services/sokect_io_service.dart';
import 'package:tabib_app/core/base_state/base_state.dart';
import 'package:tabib_app/core/error_handling/result.dart';
import 'package:tabib_app/features/doctor_flow/auth/domain/repo/auth_repo.dart';
import 'package:tabib_app/features/doctor_flow/profile/data/models/request/update_doctor_practice_request.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_practice_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/repo/doctor_profile_repo.dart';
import 'package:tabib_app/features/doctor_flow/profile/presentation/view_model/doctor_profile_state.dart';

@injectable
class DoctorProfileViewModel extends Cubit<DoctorProfileState> {
  final DoctorProfileRepo doctorProfileRepo;
  final DoctorAuthRepo authRepo;

  DoctorProfileViewModel({
    required this.doctorProfileRepo,
    required this.authRepo,
  }) : super(const DoctorProfileState());

  // =================== Profile / Personal ===================

  Future<void> loadProfile({bool showLoading = true}) async {
    if (showLoading) {
      emit(state.copyWith(profileState: BaseState.loading()));
    }
    final result = await doctorProfileRepo.getDoctorProfile();
    switch (result) {
      case Success<DoctorProfileEntity>():
        emit(state.copyWith(profileState: BaseState.loaded(result.data)));
      case Failure<DoctorProfileEntity>():
        emit(
          state.copyWith(profileState: BaseState.error(result.errorMessage)),
        );
    }
  }

  Future<void> retry() => loadProfile();

  Future<void> refreshProfile() => loadProfile(showLoading: false);

  Future<void> updateAvatar(String filePath) async {
    emit(state.copyWith(avatarState: BaseState.loading()));
    final result = await doctorProfileRepo.uploadAvatar(filePath);
    switch (result) {
      case Success<DoctorProfileEntity>():
        emit(
          state.copyWith(
            avatarState: BaseState.loaded(result.data),
            profileState: BaseState.loaded(result.data),
          ),
        );
      case Failure<DoctorProfileEntity>():
        emit(
          state.copyWith(avatarState: BaseState.error(result.errorMessage)),
        );
    }
  }

  void resetAvatarState() {
    emit(
      state.copyWith(
        avatarState: const BaseState(requestState: RequestState.init),
      ),
    );
  }

  Future<void> updatePersonalProfile({
    required String fullNameAr,
    required String fullNameEn,
    required String bioAr,
    required String bioEn,
    required int experienceYears,
    required String professionalTitle,
    required String email,
  }) async {
    emit(state.copyWith(updatePersonalState: BaseState.loading()));
    final result = await doctorProfileRepo.updateDoctorPersonalProfile(
      fullNameAr: fullNameAr.trim(),
      fullNameEn: fullNameEn.trim(),
      bioAr: bioAr.trim(),
      bioEn: bioEn.trim(),
      experienceYears: experienceYears,
      professionalTitle: professionalTitle.trim(),
      email: email.trim(),
    );
    switch (result) {
      case Success<DoctorProfileEntity>():
        emit(
          state.copyWith(
            updatePersonalState: BaseState.loaded(result.data),
            profileState: BaseState.loaded(result.data),
          ),
        );
      case Failure<DoctorProfileEntity>():
        emit(
          state.copyWith(
            updatePersonalState: BaseState.error(result.errorMessage),
          ),
        );
    }
  }

  void resetUpdatePersonalState() {
    emit(
      state.copyWith(
        updatePersonalState: const BaseState(requestState: RequestState.init),
      ),
    );
  }

  // =================== Practice & Fees ===================

  Future<void> loadPractice({bool showLoading = true}) async {
    if (showLoading) {
      emit(state.copyWith(practiceState: BaseState.loading()));
    }
    final result = await doctorProfileRepo.getDoctorPractice();
    switch (result) {
      case Success<DoctorPracticeEntity>():
        emit(state.copyWith(practiceState: BaseState.loaded(result.data)));
      case Failure<DoctorPracticeEntity>():
        emit(
          state.copyWith(practiceState: BaseState.error(result.errorMessage)),
        );
    }
  }

  Future<void> refreshPractice() => loadPractice(showLoading: false);

  Future<void> updatePractice(UpdateDoctorPracticeRequest request) async {
    emit(state.copyWith(updatePracticeState: BaseState.loading()));
    final result = await doctorProfileRepo.updateDoctorPractice(request);
    switch (result) {
      case Success<DoctorPracticeEntity>():
        emit(
          state.copyWith(
            updatePracticeState: BaseState.loaded(result.data),
            practiceState: BaseState.loaded(result.data),
          ),
        );
      case Failure<DoctorPracticeEntity>():
        emit(
          state.copyWith(
            updatePracticeState: BaseState.error(result.errorMessage),
          ),
        );
    }
  }

  Future<void> toggleOnlineStatus(bool isOnline) async {
    await updatePractice(UpdateDoctorPracticeRequest(isOnline: isOnline));
  }

  void resetUpdatePracticeState() {
    emit(
      state.copyWith(
        updatePracticeState: const BaseState(requestState: RequestState.init),
      ),
    );
  }

  // =================== Auth / Logout ===================

  Future<String?> logout() async {
    final result = await authRepo.logout();
    switch (result) {
      case Success():
        await authRepo.unregisterDevice();
        SocketIoService.close();
        return null;
      case Failure(:final errorMessage):
        return errorMessage;
    }
  }
}
