import 'package:equatable/equatable.dart';
import '../../../../features/auth/domain/entities/user_entity.dart';

abstract class RegisterPageState extends Equatable {
  const RegisterPageState();

  @override
  List<Object?> get props => [];
}

class RegisterPageInitial extends RegisterPageState {}

class RegisterPageLoading extends RegisterPageState {}

class RegisterPageSuccess extends RegisterPageState {
  final UserEntity user;

  const RegisterPageSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

class RegisterPageError extends RegisterPageState {
  final String message;

  const RegisterPageError(this.message);

  @override
  List<Object?> get props => [message];
}
