import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthState {}

class AppAuthController extends Notifier<AuthState> {
  @override
  AuthState build() => AuthState();
}
