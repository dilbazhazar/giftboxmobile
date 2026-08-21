import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../domain/premium_plan.dart';

/// Where the app stands on premium.
///
/// The server owns the truth — `AppUser.isPremium` — and will keep owning it
/// once the stores are wired: a receipt is validated there, never here, because
/// a client that decides its own entitlement is a client that can be told to
/// decide differently.
///
/// What this holds is the part that is genuinely local: which plan is being
/// looked at, whether a purchase is in flight, and a mock grant that stands in
/// for a receipt until there is one. The grant is deliberately a separate field
/// from the server's answer rather than a copy of it, so that replacing the
/// mock means deleting this and nothing else.
@immutable
class PremiumState {
  const PremiumState({
    this.plan = PremiumPlan.popular,
    this.busy = false,
    this.mockGranted = false,
    this.justPurchased = false,
  });

  final PremiumPlan plan;

  /// A purchase or a restore is running. The button is not pressable twice.
  final bool busy;

  /// Stands in for a validated receipt. Goes away with the mock.
  final bool mockGranted;

  /// Set for the one moment after a purchase succeeds, so the screen can
  /// celebrate before it closes. Cleared once it has.
  final bool justPurchased;

  PremiumState copyWith({
    PremiumPlan? plan,
    bool? busy,
    bool? mockGranted,
    bool? justPurchased,
  }) => PremiumState(
    plan: plan ?? this.plan,
    busy: busy ?? this.busy,
    mockGranted: mockGranted ?? this.mockGranted,
    justPurchased: justPurchased ?? this.justPurchased,
  );
}

class PremiumController extends StateNotifier<PremiumState> {
  PremiumController(this._ref) : super(const PremiumState());

  final Ref _ref;

  /// True when this account has premium, from either source.
  ///
  /// Reads the server first. The mock only ever adds; it cannot take premium
  /// away from an account that has it, which is what a plain override would do
  /// the moment the two disagreed.
  bool get isPremium =>
      (_ref.read(currentUserProvider)?.isPremium ?? false) || state.mockGranted;

  void select(PremiumPlan plan) {
    if (state.busy) return;
    state = state.copyWith(plan: plan);
  }

  /// Buy the selected plan.
  ///
  /// Mock: waits long enough to look like a store sheet and then says yes.
  /// The real one will hand the plan's product id to `in_app_purchase`, wait
  /// for the platform to answer, send the receipt to the server and re-read
  /// the user — at which point `mockGranted` disappears and `isPremium` is
  /// simply what the server said.
  Future<bool> purchase() async {
    if (state.busy) return false;
    state = state.copyWith(busy: true);

    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return false;

    state = state.copyWith(busy: false, mockGranted: true, justPurchased: true);
    return true;
  }

  /// Bring back a subscription bought on another device or before a reinstall.
  ///
  /// Required by both stores, and not optional: an app that takes money and
  /// then cannot find the purchase again is rejected for it.
  Future<bool> restore() async {
    if (state.busy) return false;
    state = state.copyWith(busy: true);

    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return false;

    // Nothing to find until there is a store to ask.
    state = state.copyWith(busy: false);
    return state.mockGranted;
  }

  void celebrationShown() {
    if (!mounted) return;
    state = state.copyWith(justPurchased: false);
  }
}

final premiumControllerProvider =
    StateNotifierProvider<PremiumController, PremiumState>(
      PremiumController.new,
    );

/// Whether the signed-in person has premium.
///
/// Widgets watch this rather than reaching into the user object, so that the
/// day the mock goes away nothing outside this file notices.
final isPremiumProvider = Provider<bool>((ref) {
  final granted = ref.watch(
    premiumControllerProvider.select((s) => s.mockGranted),
  );
  final fromServer = ref.watch(currentUserProvider)?.isPremium ?? false;
  return granted || fromServer;
});
