import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'location_service.dart';

/// Permission state for the whole app.
///
/// Asking is a deliberate, explained step rather than a dialog that ambushes
/// the user the instant the map builds — see `LocationPermissionScreen`.
@immutable
class LocationPermissionState {
  const LocationPermissionState({
    required this.status,
    this.resolved = false,
    this.skipped = false,
    this.requested = false,
    this.busy = false,
  });

  final LocationStatus status;

  /// False until the first check completes; the router holds on the splash
  /// screen while it is false so no screen flashes past.
  final bool resolved;

  /// The user chose to continue without granting. We stop asking, and the map
  /// falls back to its in-place prompt.
  final bool skipped;

  /// True once we have actually shown (or tried to show) the system dialog.
  final bool requested;

  /// True while a request is in flight, so the button can show progress
  /// instead of looking dead.
  final bool busy;

  bool get isGranted => status == LocationStatus.granted;

  /// True while the dedicated permission screen should be shown.
  bool get needsPrompt => resolved && !isGranted && !skipped;

  /// Android stops showing the system dialog after the user denies twice, and
  /// it reports plain `denied` rather than `deniedForever` on some versions.
  /// Once we have asked and still have nothing, the only way forward is the
  /// OS settings screen — offering the same button again is a dead end.
  bool get needsSettings =>
      status == LocationStatus.deniedForever ||
      status == LocationStatus.serviceDisabled ||
      (requested && !isGranted);

  LocationPermissionState copyWith({
    LocationStatus? status,
    bool? resolved,
    bool? skipped,
    bool? requested,
    bool? busy,
  }) => LocationPermissionState(
    status: status ?? this.status,
    resolved: resolved ?? this.resolved,
    skipped: skipped ?? this.skipped,
    requested: requested ?? this.requested,
    busy: busy ?? this.busy,
  );
}

class LocationPermissionController
    extends StateNotifier<LocationPermissionState> {
  LocationPermissionController(this._service)
    : super(const LocationPermissionState(status: LocationStatus.unknown)) {
    refresh();
  }

  final LocationService _service;

  /// Reads the current state without showing any system dialog.
  Future<void> refresh() async {
    LocationStatus status;
    try {
      status = await _service.checkPermission();
    } catch (_) {
      // A plugin failure must not leave the router stuck on the splash
      // screen: fall through to the prompt and let the user try.
      status = LocationStatus.denied;
    }
    if (!mounted) return;
    state = state.copyWith(status: status, resolved: true);
  }

  /// Triggers the platform permission dialog.
  Future<void> request() async {
    if (state.busy) return;
    state = state.copyWith(busy: true);

    LocationStatus status;
    try {
      // A plugin call that never returns would leave the button spinning
      // forever; treat silence as a denial and let the settings path take
      // over.
      status = await _service.requestPermission().timeout(
        const Duration(seconds: 30),
      );
    } catch (_) {
      status = LocationStatus.denied;
    }
    if (!mounted) return;
    state = state.copyWith(
      status: status,
      resolved: true,
      requested: true,
      busy: false,
    );
  }

  /// Sends the user to the OS screen that can undo a permanent denial, or turn
  /// location services back on.
  Future<void> openSettings() async {
    if (state.status == LocationStatus.serviceDisabled) {
      await _service.openLocationSettings();
    } else {
      await _service.openAppSettings();
    }
  }

  void skip() => state = state.copyWith(skipped: true, resolved: true);
}

final locationPermissionControllerProvider =
    StateNotifierProvider<
      LocationPermissionController,
      LocationPermissionState
    >(
      (ref) => LocationPermissionController(ref.watch(locationServiceProvider)),
    );
