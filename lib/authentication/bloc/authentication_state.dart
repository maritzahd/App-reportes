part of 'authentication_bloc.dart';

enum AuthenticationStatus { authenticated, unauthenticated }

final class AuthenticationState extends Equatable {
  const AuthenticationState._({
    this.status = AuthenticationStatus.unauthenticated,
    this.user = User.empty,
  });

  const AuthenticationState.authenticated(User user)
    : this._(status: AuthenticationStatus.authenticated, user: user);

  const AuthenticationState.unauthenticated() : this._();

  final AuthenticationStatus status;
  final User user;

  @override
  List<Object> get props => [status, user];
}
