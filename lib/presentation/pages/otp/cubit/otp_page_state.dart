import 'package:equatable/equatable.dart';

abstract class OtpPageState extends Equatable {
  const OtpPageState();

  @override
  List<Object?> get props => [];
}

class OtpPageInitial extends OtpPageState {}

class OtpPageLoading extends OtpPageState {}

class OtpPageSuccess extends OtpPageState {}

class OtpPageError extends OtpPageState {
  final String message;

  const OtpPageError(this.message);

  @override
  List<Object?> get props => [message];
}
