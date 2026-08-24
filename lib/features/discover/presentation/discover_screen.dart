import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/location/location_service.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/giftcoin.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/domain/gender.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../friends/data/friendship_repository.dart';
import '../../friends/domain/friend_models.dart';
import '../../giftbox/domain/giftbox.dart';
import '../../media/domain/media.dart';
import '../../moderation/data/report_repository.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../../premium/presentation/premium_gate.dart';
import '../data/discover_repository.dart';
import '../domain/discover_card.dart';
import 'coin_burst.dart';

/// The height of the shell's navigation bar, above the safe area.
///
/// Written down rather than measured: measuring means a second layout pass on
/// every card, to arrive at a number that changes only when somebody edits
/// `app_shell.dart`.
const _navBarHeight = 62.0;

/// How far the card's caption has to sit above the bottom of the screen.
///
/// Worked out two ways, and the larger answer wins.
///
/// The shell sets extendBody, so a Discover card runs the full height of the
/// screen and the navigation bar floats on top of it. The caption is the last
/// line in the block, so it is the line that lands underneath — and it did,
/// first on Android and then again on iOS, because the two platforms disagree
/// about what `padding.bottom` means here. On one it already accounts for the
/// bar; on the other it is only the home indicator.
///
/// Rather than pick a side, take whichever is further from the bottom edge.
/// Being too generous costs a few points of photograph. Being too mean costs
/// the caption entirely, and costs it silently — nobody reports a line they
/// were never shown.
@visibleForTesting
double bottomClearance(MediaQueryData media) =>
    math.max(media.padding.bottom, media.viewPadding.bottom + _navBarHeight) +
    AppSpacing.md;

/// The app's red, picked for whatever it is sitting on.
///
/// Discover has two surfaces and they do not follow the same rule. The pager
/// is black under every theme, because a full-bleed photograph belongs on
/// black and a white gutter down the side of somebody's picture is a border
/// nobody asked for. Everything else — the opening screen, the end of a run,
/// a failed deal — is an ordinary screen and follows the phone.
///
/// So the red is chosen per surface. On black it is the bright one; the light
/// palette's primary is a deep maroon that all but disappears there. On the
/// themed background it is whatever the theme says.
Color _accentOn(BuildContext context, {required bool photo}) =>
    photo ? AppColors.darkPrimary : context.palette.primary;

/// The pager's own red, for anything drawn over a photograph.
const _onPhotoAccent = AppColors.darkPrimary;

/// Giftboxes from cities nobody here is going to walk to, one swipe at a time.
///
/// The map is about going somewhere. This is the opposite: everything on it is
/// out of reach, and the coins are what stand in for the walk.
///
/// It opens on an explanation rather than on content. Every other feed in
/// every other app is free to scroll, and starting this one the same way would
/// have somebody discover the price by watching their balance drop. The first
/// swipe is a decision, so it gets a button.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final _pager = PageController();

  /// The cards in hand. Held here rather than read straight off the provider
  /// because the feed grows: a refill appends rather than replacing, and
  /// rebuilding the list from the provider would jump whoever is mid-swipe
  /// back to the top.
  List<DiscoverCard> _cards = [];

  final _opened = <String, DiscoverGiftbox>{};

  /// People a request has been sent to while this screen has been open.
  ///
  /// The relationship controller is autoDispose and keyed per person, so it
  /// dies with the card the moment the pager lets go of it — two swipes on and
  /// the button was offering to add somebody who was already waiting on an
  /// answer. The server now sends the real state on every deal, and this
  /// covers the gap between sending one and the next deal arriving.
  final _requested = <String>{};
  final _loading = <String>{};
  final _failed = <String>{};

  int _balance = 0;
  int _cost = 15;
  int _index = 0;

  bool _started = false;
  bool _outOfCoins = false;
  bool _refilling = false;

  /// Set once a deal comes back with nothing new in it.
  ///
  /// "The deck is empty" and "the deck has not arrived" look identical from
  /// the outside, and telling them apart is the difference between a screen
  /// that says why it is empty and a button that spins for ever. Only a
  /// completed deal can distinguish them, so only a completed deal sets this.
  bool _drained = false;

  /// Set while a deduction is on screen. Keyed so a second charge restarts the
  /// animation rather than being swallowed by the one still running.
  int? _burst;
  int _burstKey = 0;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  /// Takes the first deal, and every re-deal after a filter change.
  void _seed(DiscoverDeck deck) {
    final known = _cards.map((c) => c.id).toSet();
    final fresh = deck.items.where((c) => !known.contains(c.id)).toList();

    setState(() {
      _balance = deck.balance;
      _cost = deck.cost;
      _drained = fresh.isEmpty;
      if (_cards.isEmpty) {
        _cards = fresh;
      } else {
        _cards = [..._cards, ...fresh];
      }
    });
  }

  Future<void> _refill() async {
    if (_refilling) return;
    _refilling = true;
    try {
      final location = await ref.read(currentLocationProvider.future);
      final deck = await ref
          .read(discoverRepositoryProvider)
          .deck(
            latitude: location.latitude,
            longitude: location.longitude,
            creatorGender: ref.read(discoverGenderFilterProvider),
          );
      if (mounted) _seed(deck);
    } catch (_) {
      // Silent. The feed still has cards in it, and an error banner over a
      // photograph somebody is looking at is worse than a feed that ends.
    } finally {
      _refilling = false;
    }
  }

  /// Pays for the card that just arrived on screen, if it has not been paid
  /// for already.
  ///
  /// Driven by the page settling rather than by the swipe starting: a finger
  /// dragged halfway and let go is not a decision to spend anything.
  Future<void> _open(DiscoverCard card) async {
    if (_opened.containsKey(card.id) ||
        _loading.contains(card.id) ||
        _outOfCoins) {
      return;
    }

    setState(() => _loading.add(card.id));

    try {
      final location = await ref.read(currentLocationProvider.future);
      final result = await ref
          .read(discoverRepositoryProvider)
          .open(
            id: card.id,
            latitude: location.latitude,
            longitude: location.longitude,
          );

      if (!mounted) return;
      setState(() {
        _loading.remove(card.id);
        _failed.remove(card.id);
        _opened[card.id] = result.giftbox;
        _balance = result.balance;
        if (result.charged > 0) {
          _burst = result.charged;
          _burstKey++;
        }
      });
      if (result.charged > 0) AppHaptics.impact();
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading.remove(card.id);
        if (e.code == AppErrorCodes.giftCoinsInsufficient) {
          _outOfCoins = true;
        } else {
          _failed.add(card.id);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading.remove(card.id);
        _failed.add(card.id);
      });
    }
  }

  void _start() {
    AppHaptics.selection();
    setState(() {
      // Anything already paid for comes out of the deck first. It was dealt
      // before the balance ran out, and dealing it again looks exactly like
      // being charged twice for it — which was the report: cancel the shop,
      // press start, and the Giftbox you had just bought is back on screen as
      // though the money had bought nothing.
      _cards = _cards.where((c) => !_opened.containsKey(c.id)).toList();
      _index = 0;
      _started = true;
    });
    if (_pager.hasClients) _pager.jumpToPage(0);
    if (_cards.isNotEmpty) _open(_cards.first);
  }

  /// The last card that was actually paid for, if there is one.
  int? get _lastPaid {
    for (var i = _index; i >= 0; i--) {
      if (i < _cards.length && _opened.containsKey(_cards[i].id)) return i;
    }
    return null;
  }

  void _onPage(int index) {
    setState(() => _index = index);
    // The trailing page is a sentence, not a Giftbox.
    if (index < _cards.length) _open(_cards[index]);
    // Topped up three from the end, so the refill lands before anybody
    // reaches it.
    if (index >= _cards.length - 3) _refill();
  }

  /// Changes what gets dealt from here on, and nothing that is already dealt.
  ///
  /// It used to empty the deck and jump to the top, which took the photograph
  /// somebody was looking at off the screen — a Giftbox they had just paid
  /// fifteen coins for, removed because they touched a filter. The filter is
  /// about the next card, not this one.
  ///
  /// So the card on screen and everything behind it stay exactly where they
  /// are, and only the cards nobody has reached yet are thrown away and
  /// re-dealt under the new rule.
  void _setFilter(Gender? value) {
    if (value == ref.read(discoverGenderFilterProvider)) return;
    AppHaptics.selection();
    setState(() {
      _cards = _started
          ? _cards.take(_index + 1).toList()
          // Before the first swipe there is nothing on screen to protect.
          : <DiscoverCard>[];
      _outOfCoins = false;
      _drained = false;
      _failed.clear();
    });
    ref.read(discoverGenderFilterProvider.notifier).state = value;
  }

  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(discoverDeckProvider);
    final palette = context.palette;

    // The page past the last card. It is a sentence rather than a Giftbox, so
    // it is not a photograph either, and everything below follows from that.
    final onTrailing = _drained && _index >= _cards.length;

    // Whether a photograph is what is on screen. Everything about how this
    // screen is painted follows from it.
    final onPhoto = _started && _cards.isNotEmpty && !onTrailing;

    // The deal has come back, one way or the other. "Empty" and "has not
    // arrived" look identical from the outside, and the opening button must
    // not sit disabled waiting for a deck that is never going to fill.
    final resolved = deck.hasValue || deck.hasError;

    ref.listen(discoverDeckProvider, (_, next) {
      final value = next.valueOrNull;
      if (value != null) _seed(value);
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: onPhoto || Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: onPhoto ? Colors.black : palette.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // The opening screen comes first even when there is nothing to
            // deal. Putting "you have seen everything" in its place answers a
            // question nobody has asked yet — and the button that used to sit
            // here instead was worse: disabled while the deck was empty, and
            // a deck that has already come back empty never fills.
            if (!_started)
              _Intro(cost: _cost, ready: resolved, onStart: _start)
            else if (_cards.isEmpty)
              // A deal that failed is not the same as a deal that came back
              // empty, and saying "you have seen everything" to somebody whose
              // connection dropped would be the app inventing an explanation.
              deck.hasError
                  ? _Failed(onRetry: () => ref.invalidate(discoverDeckProvider))
                  : _drained
                  ? _Exhausted(onBack: () => context.go(AppRoutes.map))
                  : Center(
                      child: CircularProgressIndicator(color: palette.primary),
                    )
            else
              PageView.builder(
                controller: _pager,
                scrollDirection: Axis.vertical,
                onPageChanged: _onPage,
                // One page past the end once the deals stop producing
                // anything, so the run finishes on a sentence rather than on a
                // swipe that does not move.
                itemCount: _cards.length + (_drained ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i >= _cards.length) {
                    return _Exhausted(onBack: () => context.go(AppRoutes.map));
                  }
                  final card = _cards[i];
                  return _Card(
                    card: card,
                    onProfile: () =>
                        context.push(AppRoutes.person(card.creator.id)),
                    requested: _requested.contains(card.creator.id),
                    onRequested: () =>
                        setState(() => _requested.add(card.creator.id)),
                    opened: _opened[card.id],
                    loading: _loading.contains(card.id),
                    failed: _failed.contains(card.id),
                    showHint: i == 0 && _index == 0,
                    onRetry: () => _open(card),
                  );
                },
              ),

            _TopBar(
              onPhoto: onPhoto,
              balance: _balance,
              selected: ref.watch(discoverGenderFilterProvider),
              mine: ref.watch(currentUserProvider)?.gender,
              onFilter: _setFilter,
              onBuy: () => context.push(AppRoutes.buyGiftCoins),
            ),

            if (_burst != null)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 52,
                right: AppSpacing.lg + 10,
                child: CoinBurst(
                  key: ValueKey(_burstKey),
                  amount: _burst!,
                  onDone: () {
                    if (mounted) setState(() => _burst = null);
                  },
                ),
              ),

            if (_outOfCoins)
              _OutOfCoins(
                cost: _cost,
                onBuy: () async {
                  await context.push(AppRoutes.buyGiftCoins);
                  if (!mounted) return;
                  // Back from the shop: try the card they were stopped on.
                  setState(() => _outOfCoins = false);
                  if (_index < _cards.length) _open(_cards[_index]);
                },
                onClose: () {
                  setState(() => _outOfCoins = false);
                  // Back to the last one they paid for rather than out to the
                  // opening screen. Leaving somebody on a card that cannot
                  // open shows them a black rectangle; sending them to the
                  // start deals the feed again from a card they already own.
                  final paid = _lastPaid;
                  if (paid != null && _pager.hasClients) {
                    _pager.animateToPage(
                      paid,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                    );
                  } else {
                    setState(() => _started = false);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// What the feed is and what it costs, before any of it is bought.
class _Intro extends StatelessWidget {
  const _Intro({
    required this.cost,
    required this.ready,
    required this.onStart,
  });

  final int cost;
  final bool ready;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final accent = _accentOn(context, photo: false);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          80,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          children: [
            const Spacer(),

            Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.12),
                border: Border.all(color: accent.withValues(alpha: 0.40)),
              ),
              child: Icon(
                Icons.travel_explore_rounded,
                size: 40,
                color: accent,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            Text(
              l10n.discoverIntroTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 23,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: palette.text,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.discoverIntroBody,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, color: palette.mutedText),
            ),

            const Spacer(),

            // The price, set apart and said plainly. Buried in the paragraph
            // above it would be a thing people agree to without reading; this
            // is the sentence the whole screen exists to deliver.
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                color: palette.surface2,
                border: Border.all(color: palette.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const GiftCoinMark(size: 22),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.discoverIntroCost(cost),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: palette.mutedText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: ready ? onStart : null,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: palette.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                child: ready
                    ? Text(
                        l10n.discoverStart,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.onPrimary,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The filter on the left, the balance on the right.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onPhoto,
    required this.balance,
    required this.selected,
    required this.mine,
    required this.onFilter,
    required this.onBuy,
  });

  /// Whether these controls are floating over somebody's photograph.
  ///
  /// Over a picture they have to be their own dark scrim or they disappear
  /// into whatever happens to be behind them. Over the opening screen that
  /// same scrim is a pair of black lozenges on a white page, which reads as
  /// two controls borrowed from a different app.
  final bool onPhoto;

  final int balance;
  final Gender? selected;
  final Gender? mine;
  final ValueChanged<Gender?> onFilter;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final other = mine?.opposite;

    final tray = onPhoto
        ? Colors.black.withValues(alpha: 0.5)
        : palette.surface2;
    final edge = onPhoto
        ? Colors.white.withValues(alpha: 0.12)
        : palette.border;
    final accent = _accentOn(context, photo: onPhoto);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (other == null)
              const SizedBox.shrink()
            else
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  color: tray,
                  border: Border.all(color: edge),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Chip(
                      onPhoto: onPhoto,
                      label: l10n.filterAll,
                      selected: selected == null,
                      onTap: () => onFilter(null),
                    ),
                    _Chip(
                      onPhoto: onPhoto,
                      label: other == Gender.female
                          ? l10n.genderFemale
                          : l10n.genderMale,
                      icon: other == Gender.female
                          ? Icons.female_rounded
                          : Icons.male_rounded,
                      selected: selected == other,
                      onTap: () => onFilter(other),
                    ),
                  ],
                ),
              ),

            // The balance and the way to add to it, in one frame. Separating
            // them would leave somebody who has just watched their coins run
            // out looking around the screen for the shop.
            Container(
              padding: const EdgeInsets.fromLTRB(10, 5, 5, 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                color: tray,
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GiftCoinMark(size: 18),
                  const SizedBox(width: 5),
                  Text(
                    formatGiftCoins(context, balance),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: onPhoto ? Colors.white : palette.text,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Semantics(
                    button: true,
                    label: l10n.buyGiftCoins,
                    child: GestureDetector(
                      onTap: onBuy,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.onPhoto,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final bool onPhoto;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = _accentOn(context, photo: onPhoto);
    final quiet = onPhoto ? Colors.white70 : palette.mutedText;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: selected ? accent : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: selected ? Colors.white : quiet),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : quiet,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One Giftbox, filling the screen.
class _Card extends ConsumerWidget {
  const _Card({
    required this.card,
    required this.opened,
    required this.loading,
    required this.failed,
    required this.showHint,
    required this.onRetry,
    required this.onProfile,
    required this.requested,
    required this.onRequested,
  });

  final DiscoverCard card;
  final VoidCallback onProfile;
  final bool requested;
  final VoidCallback onRequested;
  final DiscoverGiftbox? opened;
  final bool loading;
  final bool failed;
  final bool showHint;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final media = opened?.media ?? const <Media>[];

    return Stack(
      fit: StackFit.expand,
      children: [
        if (media.isEmpty)
          const ColoredBox(color: Color(0xFF121214))
        else if (media.length == 1)
          AppImage(media: media.first, fit: BoxFit.cover)
        else
          PageView(
            children: [
              for (final item in media)
                AppImage(media: item, fit: BoxFit.cover),
            ],
          ),

        if (loading)
          const Center(child: CircularProgressIndicator(color: Colors.white54))
        else if (failed)
          Center(
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: Text(
                l10n.retry,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),

        // Reads the photograph off the bottom edge. Without it a light picture
        // and white text are the same colour.
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 260,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC000000)],
              ),
            ),
          ),
        ),

        Positioned(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          bottom: bottomClearance(MediaQuery.of(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // Photo and name are one target, the way they are on a
                  // Giftbox: somebody who wants to know who left this taps the
                  // face, and a face that does nothing when tapped reads as a
                  // broken app rather than a decision.
                  Expanded(
                    child: GestureDetector(
                      onTap: onProfile,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          UserAvatar(
                            media: card.creator.avatar,
                            fallbackLabel: card.creator.username,
                            size: 40,
                            isPremium: card.isPremiumCreator,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '@${card.creator.username}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                // Where, not where exactly. A town and a rounded
                                // distance is the most that can be said about a
                                // stranger's whereabouts without saying where they are.
                                Text(
                                  [
                                    if (card.city != null) card.city!,
                                    l10n.distanceAway(
                                      Formatters.distance(
                                        card.approximateDistanceMeters,
                                      ),
                                    ),
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  _AddFriend(
                    creator: card.creator,
                    requested: requested,
                    onRequested: onRequested,
                  ),

                  IconButton(
                    // A flag rather than three dots. The dots are the gesture
                    // for "there is a menu here", and there is not — there is
                    // one action, and naming it is what makes it findable by
                    // somebody who needs it in a hurry.
                    //
                    // Reachable on every card, which the stores require of a
                    // feed that hands strangers to people.
                    onPressed: () => showReportSheet(
                      context,
                      ref,
                      target: ReportTarget.giftbox,
                      targetId: card.id,
                      title: l10n.reportGiftboxTitle,
                    ),
                    icon: const Icon(Icons.flag_outlined, color: Colors.white),
                    tooltip: l10n.report,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 40,
                      height: 40,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),

              if (opened?.caption != null && opened!.caption!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  opened!.caption!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                    color: Colors.white,
                  ),
                ),
              ],

              if (showHint) ...[
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 18,
                      color: Colors.white38,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.discoverSwipeHint,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white38,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Sending a friend request from the feed.
///
/// The whole point of Discover is meeting somebody four hundred kilometres
/// away, and until now the only way to act on that was to leave the feed,
/// find the profile and come back. One tap, in the place the eye already is.
///
/// The daily allowance is the server's to enforce and the sheet's to explain.
/// A free account gets ten a day; a subscription gets as many as it likes.
/// Neither number is written here — the request is sent, and if it comes back
/// refused the limit sheet says which limit and how long is left.
class _AddFriend extends ConsumerWidget {
  const _AddFriend({
    required this.creator,
    required this.requested,
    required this.onRequested,
  });

  final GiftboxCreator creator;

  /// Whether this screen has already sent one, whatever the card says.
  final bool requested;

  final VoidCallback onRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Seeded from what the screen knows first and the card second. A card
    // dealt before the request was sent still says NONE, and seeding from it
    // would offer to send a second one.
    final seed = requested && creator.state == FriendshipState.none
        ? FriendshipState.pendingOutgoing
        : creator.state;
    final key = (userId: creator.id, seed: seed);
    final status = ref.watch(friendshipProvider(key));

    final icon = switch (status.state) {
      FriendshipState.friends => Icons.how_to_reg_rounded,
      FriendshipState.pendingOutgoing => Icons.hourglass_top_rounded,
      FriendshipState.pendingIncoming => Icons.person_add_alt_1,
      FriendshipState.blocked => Icons.block,
      FriendshipState.none => Icons.person_add_alt,
    };

    // Only one of the five states is something to do from here. Waiting,
    // already friends and blocked are all states a button would be lying
    // about, so it goes quiet and stays as a label.
    final canSend = status.state == FriendshipState.none && !status.isBusy;

    return IconButton(
      tooltip: l10n.addFriend,
      // Two full-size buttons would take ninety-six points out of a row whose
      // job is to carry a name. Tightened so the name keeps its room on a
      // narrow phone rather than being ellipsed to make space for icons.
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
      icon: Icon(icon, color: canSend ? Colors.white : Colors.white38),
      onPressed: canSend
          ? () async {
              AppHaptics.selection();
              try {
                await ref
                    .read(friendshipProvider(key).notifier)
                    .sendRequest(creator.id);
                onRequested();
              } on AppException catch (e) {
                if (!context.mounted) return;
                // The free plan's ten a day, with the countdown to midnight.
                if (LimitNotice.show(context, e.code)) return;
                AppFeedback.error(context, l10n.errorGeneric);
              }
            }
          : null,
    );
  }
}

/// The deal did not arrive.
class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_rounded, size: 40, color: palette.mutedText),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.errorGeneric,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: palette.mutedText),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(l10n.retry),
            style: TextButton.styleFrom(
              foregroundColor: _accentOn(context, photo: false),
            ),
          ),
        ],
      ),
    );
  }
}

/// The end of the run.
///
/// Shown in two places for the same reason: instead of the opening screen when
/// there was never anything to deal, and as one page past the last card when
/// the deals stop producing anything. Both are the same fact — there is
/// nothing here right now — and the fact deserves a sentence rather than a
/// control that refuses to respond.
class _Exhausted extends StatelessWidget {
  const _Exhausted({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final accent = _accentOn(context, photo: false);

    // Its own background rather than the scaffold's. It is also the last page
    // of a pager whose other pages are photographs on black, and a panel that
    // let that black through would be the one screen in the app that ignores
    // the phone's theme.
    return ColoredBox(
      color: palette.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // An icon rather than the emoji this copy was written with.
              //
              // Emoji are drawn from the system font, which is the one font
              // an app does not ship and cannot check: 🥹 is from 2021 and
              // comes out as an empty box on any phone whose emoji font
              // predates it — which is what happened. There is no set of
              // emoji that is safe on every Android and iOS version at once,
              // today and after the next release. Material icons are compiled
              // into the app, so this renders identically everywhere or not
              // at all, and "not at all" cannot happen.
              Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.12),
                ),
                child: Icon(
                  Icons.check_circle_outline_rounded,
                  size: 38,
                  color: accent,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              Text(
                l10n.discoverEmpty,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                  color: palette.text,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.discoverEmptyBody,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: palette.mutedText,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(l10n.discoverBack),
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.text,
                  side: BorderSide(color: accent, width: 1.5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The feed stops here until the balance moves.
///
/// Over the card rather than replacing it, so what they were about to open
/// stays visible behind. The way out is the shop; there is nothing to retry.
class _OutOfCoins extends StatelessWidget {
  const _OutOfCoins({
    required this.cost,
    required this.onBuy,
    required this.onClose,
  });

  final int cost;
  final VoidCallback onBuy;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ColoredBox(
      color: const Color(0xE6000000),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const GiftCoinMark(size: 64),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.discoverInsufficient,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.discoverInsufficientBody(cost),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: Colors.white60),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onBuy,
                  style: FilledButton.styleFrom(
                    backgroundColor: _onPhotoAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  child: Text(
                    l10n.buyGiftCoins,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: onClose,
                child: Text(
                  l10n.cancel,
                  style: const TextStyle(color: Colors.white54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
