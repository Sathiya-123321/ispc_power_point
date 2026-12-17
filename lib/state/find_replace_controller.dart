import 'package:flutter_riverpod/flutter_riverpod.dart';

class FindReplaceState {
  final String query;
  FindReplaceState({this.query = ''});
}

class FindReplaceNotifier extends Notifier<FindReplaceState> {
  @override
  FindReplaceState build() => FindReplaceState();
}
