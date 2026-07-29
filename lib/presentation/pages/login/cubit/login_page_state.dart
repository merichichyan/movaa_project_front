import 'package:equatable/equatable.dart';
import '../../../../features/auth/domain/entities/user_entity.dart';

abstract class LoginPageState extends Equatable {
  const LoginPageState();

  @override
  List<Object?> get props => [];
}

class LoginPageInitial extends LoginPageState {}

class LoginPageLoading extends LoginPageState {}

class LoginPageSuccess extends LoginPageState {
  final UserEntity user;

  const LoginPageSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

class LoginPageError extends LoginPageState {
  final String message;

  const LoginPageError(this.message);

  @override
  List<Object?> get props => [message];
}
