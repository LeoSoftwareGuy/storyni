import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.email,
    this.username,
    this.createdAt,
    this.provider,
  });

  final String id;
  final String email;
  final String? username;

  final DateTime? createdAt;

  /// How the account was made: `email`, `apple` or `google`.
  final String? provider;

  @override
  List<Object?> get props => [id, email, username, createdAt, provider];
}
