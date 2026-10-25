import 'package:equatable/equatable.dart';
import 'package:tabib_app/core/base_state/base_state.dart';
import 'package:tabib_app/features/doctor_flow/profile/domain/entities/doctor_profile_entity.dart';

class DoctorProfileState extends Equatable {
  final BaseState<DoctorProfileEntity> profileState;
  final BaseState<DoctorProfileEntity> avatarState;

  const DoctorProfileState({
    this.profileState = const BaseState(requestState: RequestState.init),
    this.avatarState = const BaseState(requestState: RequestState.init),
  });

  DoctorProfileState copyWith({
    BaseState<DoctorProfileEntity>? profileState,
    BaseState<DoctorProfileEntity>? avatarState,
  }) {
    return DoctorProfileState(
      profileState: profileState ?? this.profileState,
      avatarState: avatarState ?? this.avatarState,
    );
  }

  @override
  List<Object?> get props => [profileState, avatarState];
}
