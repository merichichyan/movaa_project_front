import 'package:equatable/equatable.dart';

abstract class AccountActivationPageState extends Equatable {
  const AccountActivationPageState();

  @override
  List<Object?> get props => [];
}

class AccountActivationPageInitial extends AccountActivationPageState {}

class AccountActivationPageLoading extends AccountActivationPageState {}

class AccountActivationPageSuccess extends AccountActivationPageState {}

class AccountActivationPageError extends AccountActivationPageState {
  final String message;

  const AccountActivationPageError(this.message);

  @override
  List<Object?> get props => [message];
}
