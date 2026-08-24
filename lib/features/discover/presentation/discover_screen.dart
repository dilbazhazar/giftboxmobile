import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/feedback/app_haptics.dart';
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
import '../../media/domain/media.dart';
import '../../moderation/data/report_repository.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../data/discover_repository.dart';
import '../domain/discover_card.dart';
import 'coin_burst.dart';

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
  final _loading = <String>{};
  final _failed = <String>{};

  int _balance = 0;
  int _cost = 15;
  int _index = 0;

  bool _started = false;
  bool _outOfCoins = false;
  bool _refilling = false;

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
    setState(() => _started = true);
    if (_cards.isNotEmpty) _open(_cards.first);
  }

  void _onPage(int index) {
    setState(() => _index = index);
    if (index < _cards.length) _open(_cards[index]);
    // Topped up three from the end, so the refill lands before anybody
    // reaches it.
    if (index >= _cards.length - 3) _refill();
  }

  void _setFilter(Gender? value) {
    if (value == ref.read(discoverGenderFilterProvider)) return;
    AppHaptics.selection();
    setState(() {
      _cards = [];
      _index = 0;
      _outOfCoins = false;
      _failed.clear();
    });
    ref.read(discoverGenderFilterProvider.notifier).state = value;
    if (_pager.hasClients) _pager.jumpToPage(0);
  }

  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(discoverDeckProvider);

    ref.listen(discoverDeckProvider, (_, next) {
      final value = next.valueOrNull;
      if (value != null) _seed(value);
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (!_started)
              _Intro(cost: _cost, ready: _cards.isNotEmpty, onStart: _start)
            else if (_cards.isEmpty)
              deck.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white54),
                    )
                  : _Empty(onBack: () => setState(() => _started = false))
            else
              PageView.builder(
                controller: _pager,
                scrollDirection: Axis.vertical,
                onPageChanged: _onPage,
                itemCount: _cards.length,
                itemBuilder: (context, i) {
                  final card = _cards[i];
                  return _Card(
                    card: card,
                    opened: _opened[card.id],
                    loading: _loading.contains(card.id),
                    failed: _failed.contains(card.id),
                    showHint: i == 0 && _index == 0,
                    onRetry: () => _open(card),
                  );
                },
              ),

            _TopBar(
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
                onClose: () => setState(() {
                  _outOfCoins = false;
                  _started = false;
                }),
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
                color: AppColors.premium.withValues(alpha: 0.14),
                border: Border.all(
                  color: AppColors.premium.withValues(alpha: 0.45),
                ),
              ),
              child: const Icon(
                Icons.travel_explore_rounded,
                size: 40,
                color: AppColors.premium,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            Text(
              l10n.discoverIntroTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 23,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.discoverIntroBody,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14.5, color: Colors.white60),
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
                color: Colors.white.withValues(alpha: 0.06),
                border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const GiftCoinMark(size: 22),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.discoverIntroCost(cost),
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: Colors.white70,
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
                  backgroundColor: AppColors.premium,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.white12,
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
                    : const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white54,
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
    required this.balance,
    required this.selected,
    required this.mine,
    required this.onFilter,
    required this.onBuy,
  });

  final int balance;
  final Gender? selected;
  final Gender? mine;
  final ValueChanged<Gender?> onFilter;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final other = mine?.opposite;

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
                  color: Colors.black.withValues(alpha: 0.5),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Chip(
                      label: l10n.filterAll,
                      selected: selected == null,
                      onTap: () => onFilter(null),
                    ),
                    _Chip(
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
                color: Colors.black.withValues(alpha: 0.5),
                border: Border.all(
                  color: AppColors.premium.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GiftCoinMark(size: 18),
                  const SizedBox(width: 5),
                  Text(
                    formatGiftCoins(context, balance),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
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
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.premium,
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
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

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
            color: selected ? palette.primary : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 13,
                  color: selected ? palette.onPrimary : Colors.white70,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? palette.onPrimary : Colors.white70,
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
  });

  final DiscoverCard card;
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
              for (final item in media) AppImage(media: item, fit: BoxFit.cover),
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
          bottom: AppSpacing.xxl + 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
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
                  IconButton(
                    // Reachable on every card, which the stores require of a
                    // feed that hands strangers to people.
                    onPressed: () => showReportSheet(
                      context,
                      ref,
                      target: ReportTarget.giftbox,
                      targetId: card.id,
                      title: l10n.reportGiftboxTitle,
                    ),
                    icon: const Icon(Icons.more_horiz, color: Colors.white),
                    tooltip: l10n.report,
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

class _Empty extends StatelessWidget {
  const _Empty({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.explore_off_rounded,
              size: 44,
              color: Colors.white24,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.discoverEmpty,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.discoverEmptyBody,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: Colors.white54),
            ),
            const SizedBox(height: AppSpacing.xl),
            TextButton(
              onPressed: onBack,
              child: Text(
                l10n.cancel,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ],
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
                    backgroundColor: AppColors.premium,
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
