import 'package:equatable/equatable.dart';
import 'package:tabib_app/core/base_state/base_state.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_practice_entity.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';

class DoctorProfileState extends Equatable {
  final BaseState<DoctorProfileEntity> profileState;
  final BaseState<DoctorProfileEntity> avatarState;
  final BaseState<DoctorProfileEntity> updatePersonalState;
  final BaseState<DoctorPracticeEntity> practiceState;
  final BaseState<DoctorPracticeEntity> updatePracticeState;

  const DoctorProfileState({
    this.profileState = const BaseState(requestState: RequestState.init),
    this.avatarState = const BaseState(requestState: RequestState.init),
    this.updatePersonalState = const BaseState(requestState: RequestState.init),
    this.practiceState = const BaseState(requestState: RequestState.init),
    this.updatePracticeState = const BaseState(requestState: RequestState.init),
  });

  DoctorProfileState copyWith({
    BaseState<DoctorProfileEntity>? profileState,
    BaseState<DoctorProfileEntity>? avatarState,
    BaseState<DoctorProfileEntity>? updatePersonalState,
    BaseState<DoctorPracticeEntity>? practiceState,
    BaseState<DoctorPracticeEntity>? updatePracticeState,
  }) {
    return DoctorProfileState(
      profileState: profileState ?? this.profileState,
      avatarState: avatarState ?? this.avatarState,
      updatePersonalState: updatePersonalState ?? this.updatePersonalState,
      practiceState: practiceState ?? this.practiceState,
      updatePracticeState: updatePracticeState ?? this.updatePracticeState,
    );
  }

  @override
  List<Object?> get props => [
        profileState,
        avatarState,
        updatePersonalState,
        practiceState,
        updatePracticeState,
      ];
}
