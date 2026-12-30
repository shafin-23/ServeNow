import 'package:flutter_riverpod/flutter_riverpod.dart';

class SelectedLocationNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setLocation(String? location) {
    final trimmed = location?.trim();
    state = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

final selectedLocationProvider =
    NotifierProvider<SelectedLocationNotifier, String?>(
  SelectedLocationNotifier.new,
);
