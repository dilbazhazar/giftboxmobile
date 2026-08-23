import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/location/location_permission_controller.dart';
import '../../premium/data/visitors_repository.dart';
import '../../../core/location/location_service.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/countdown.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../giftbox/data/giftbox_repository.dart';
import '../../giftbox/domain/giftbox.dart';
import '../data/map_styles.dart';
import '../data/marker_icon_factory.dart';
import '../domain/marker_cluster.dart';
import '../../notifications/data/notification_controller.dart';
import 'giftbox_ring.dart';
import 'hotspot_flame.dart';
import '../../friends/data/friendship_repository.dart';
import '../../premium/data/premium_controller.dart';
import '../../premium/presentation/premium_map_entry.dart';

/// The product opens here. Everything else is secondary to this screen.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  GoogleMapController? _controller;

  Set<Marker> _markers = const {};

  /// What the map is currently grouped into, so the overlays know where the
  /// crowded ones are.
  List<MapCluster> _clusters = const [];
  BitmapDescriptor? _userDot;

  /// The group the user opened, shown as a ring of its members.
  MapCluster? _openCluster;

  /// Which Giftboxes were in it when it opened.
  ///
  /// Matched on rather than the group's id, because the id names its members
  /// and opening one of them changes the membership: the Giftbox just watched
  /// drops off the map, the group shrinks, and a menu that closed itself at
  /// that moment would be closing exactly when the user came back to it.
  Set<String> _openMembers = const {};

  /// Where the camera is, so an overlay can be pinned to a coordinate.
  ///
  /// Tracked rather than asked of the controller: `getScreenCoordinate` is
  /// asynchronous and answers in device pixels on one platform and logical
  /// points on the other.
  CameraPosition? _camera;

  /// The map's insets. Also what shifts the camera's own centre, so the
  /// projection has to know about them.
  static const _mapPadding = EdgeInsets.only(bottom: 150, top: 90);

  /// Cheap fingerprint of everything the marker set depends on. Re-rendering
  /// only when it changes is what keeps a minute-by-minute countdown off the
  /// render thread.
  String _markerSignature = '';

  double _zoom = 15.5;
  Brightness? _brightness;
  bool _followedUser = false;

  /// The out-of-range Giftbox the user just tapped. Tapping one must not open
  /// the detail screen — the answer ("too far") belongs on the map.
  Giftbox? _outOfRange;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (_brightness != brightness) {
      _brightness = brightness;
      _userDot = null;
      _markerSignature = '';
    }
  }

  List<Giftbox> _lastGiftboxes = const [];

  /// Giftboxes appear and expire while the map is open, so it re-reads itself
  /// rather than showing whatever was true when it was first opened. A minute
  /// is far below the 24-hour lifetime and well above what the eye notices.
  static const _autoRefresh = Duration(minutes: 1);

  Timer? _refreshTimer;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(_autoRefresh, (_) => _refresh(silent: true));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  /// Re-reads the map.
  ///
  /// [silent] is the timer's pass: it must not spin the button or nag with a
  /// message, because nobody asked for it.
  Future<void> _refresh({bool silent = false}) async {
    if (_refreshing) return;
    if (!silent) {
      AppHaptics.selection();
      setState(() => _refreshing = true);
    }

    try {
      ref.invalidate(nearbyGiftboxesProvider);
      // The badge rides the same cadence: requests can arrive while the map
      // sits open, and the socket may not be there to say so.
      ref.invalidate(friendRequestsProvider);
      await ref.read(nearbyGiftboxesProvider.future);
    } catch (_) {
      if (mounted && !silent) {
        AppFeedback.error(context, AppLocalizations.of(context).errorGeneric);
      }
    } finally {
      if (mounted && !silent) setState(() => _refreshing = false);
    }
  }

  AppPalette get _palette =>
      _brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;

  Future<void> _syncMarkers(List<Giftbox> giftboxes, DateTime now) async {
    final detail = MarkerDetail.forZoom(_zoom);
    final isDark = _brightness == Brightness.dark;
    final factory = ref.read(markerIconFactoryProvider);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    // Grouped by where they land on screen, not by how far apart they are on
    // the ground: that distinction is the whole reason nudging pins a fixed
    // few metres never separated them.
    final clusters = MarkerClusterer.cluster(giftboxes, zoom: _zoom);

    final signature = StringBuffer('$detail|$isDark');
    final progresses = <String, double>{};
    for (final giftbox in giftboxes) {
      final progress = Countdown.progress(
        createdAt: giftbox.createdAt,
        expiresAt: giftbox.expiresAt,
        now: now,
      );
      progresses[giftbox.id] = progress;
    }
    for (final cluster in clusters) {
      signature.write('|${cluster.id}');
      if (cluster.isSingle) {
        signature.write(
          ':${(progresses[cluster.first.id]! * MarkerIconFactory.progressBuckets).round()}',
        );
      }
    }
    if (signature.toString() == _markerSignature) return;
    _markerSignature = signature.toString();

    final markers = <Marker>{};

    _userDot ??= BitmapDescriptor.bytes(
      await factory.renderUserDot(palette: _palette, devicePixelRatio: dpr),
      imagePixelRatio: dpr,
    );

    Future<Marker> single(Giftbox giftbox, LatLng position, int z) async =>
        Marker(
          markerId: MarkerId(giftbox.id),
          position: position,
          icon: await factory.resolve(
            // Nobody's face on the map: the Giftbox mark stands for every one
            // of them, and no stranger's avatar is fetched to draw it.
            avatarKey: '',
            initials: '',
            progress: progresses[giftbox.id] ?? 0,
            isMine: false,
            detail: detail,
            palette: _palette,
            isDark: isDark,
            devicePixelRatio: dpr,
          ),
          anchor: const Offset(0.5, 0.5),
          consumeTapEvents: true,
          // Above the position dot. Maps hit-tests by z-order, so a Giftbox
          // dropped where you are standing must outrank it — otherwise the
          // dot silently swallows the tap and the box looks broken.
          zIndexInt: z,
          onTap: () => _onMarkerTap(giftbox),
        );

    // A group that has been opened can stop existing between refreshes — one
    // of its members expires, or a zoom splits it — and leaving it marked open
    // would keep a ring on screen that nothing is anchoring.
    MapCluster? stillOpen;

    for (final cluster in clusters) {
      if (cluster.isSingle) {
        markers.add(
          await single(
            cluster.first,
            LatLng(cluster.latitude, cluster.longitude),
            2,
          ),
        );
        continue;
      }

      if (_openMembers.isNotEmpty &&
          cluster.items.any((g) => _openMembers.contains(g.id))) {
        stillOpen = cluster;
      }

      markers.add(
        Marker(
          markerId: MarkerId(cluster.id),
          position: LatLng(cluster.latitude, cluster.longitude),
          icon: await factory.resolveCluster(
            count: cluster.count,
            openable: cluster.hasOpenable,
            hot: cluster.isHot,
            detail: detail,
            palette: _palette,
            isDark: isDark,
            devicePixelRatio: dpr,
          ),
          anchor: const Offset(0.5, 0.5),
          consumeTapEvents: true,
          zIndexInt: 3,
          onTap: () => _onClusterTap(cluster),
        ),
      );
    }

    if (!mounted) return;
    setState(() {
      _markers = markers;
      _clusters = clusters;
      _openCluster = stillOpen;
      _openMembers = stillOpen == null
          ? const {}
          : stillOpen.items.map((g) => g.id).toSet();
    });
  }

  /// Opens a group as a ring, or zooms into one too big to be a ring.
  ///
  /// Both are one tap. A ring of forty is a wall of confetti rather than a
  /// choice, and zooming splits a group that big into several that each open
  /// comfortably.
  void _onClusterTap(MapCluster cluster) {
    AppHaptics.impact();

    if (cluster.count > MarkerClusterer.maxRingMembers) {
      final bounds = MarkerClusterer.boundsOf(cluster);
      _controller?.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(bounds.south, bounds.west),
            northeast: LatLng(bounds.north, bounds.east),
          ),
          64,
        ),
      );
      _closeRing();
      return;
    }

    setState(() {
      _openCluster = cluster;
      _openMembers = cluster.items.map((g) => g.id).toSet();
      _outOfRange = null;
    });
  }

  void _closeRing() {
    if (_openCluster == null && _openMembers.isEmpty) return;
    setState(() {
      _openCluster = null;
      _openMembers = const {};
    });
  }

  /// Where a coordinate sits on screen right now.
  Offset? _anchorOf(double latitude, double longitude, Size viewport) {
    final camera = _camera;
    if (camera == null) return null;

    return MapProjection.screenOffset(
      latitude: latitude,
      longitude: longitude,
      cameraLatitude: camera.target.latitude,
      cameraLongitude: camera.target.longitude,
      zoom: camera.zoom,
      viewport: viewport,
      padding: _mapPadding,
    );
  }

  void _onMarkerTap(Giftbox giftbox) {
    AppHaptics.selection();
    if (giftbox.canOpen) {
      // The ring is left open on purpose. Coming back from a Giftbox to find
      // the group you were working through has closed itself is exactly the
      // moment a menu should not have.
      setState(() => _outOfRange = null);
      context.push(AppRoutes.giftbox(giftbox.id));
      return;
    }

    // "Too far" is answered on the map, and the ring's scrim covers the map.
    // So the ring stands aside to let the answer through.
    setState(() {
      _openCluster = null;
      _openMembers = const {};
      _outOfRange = giftbox;
    });
  }

  Future<void> _recenter(UserLocation location) async {
    await _controller?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(location.latitude, location.longitude),
        15.5,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final brightness = Theme.of(context).brightness;
    final locationAsync = ref.watch(currentLocationProvider);
    // Held on to across refreshes: while the next page is in flight the
    // provider has no value, and letting the markers vanish for a moment
    // every minute would be worse than showing slightly stale ones.
    final nearby = ref.watch(nearbyGiftboxesProvider);
    final giftboxes = nearby.valueOrNull ?? _lastGiftboxes;
    if (nearby.valueOrNull != null) _lastGiftboxes = nearby.valueOrNull!;
    final radius = ref.watch(accessRadiusProvider);
    final nearest = ref.watch(nearestGiftboxProvider);

    // One clock drives every ring on the map.
    final now = ref.watch(countdownTickProvider).valueOrNull ?? DateTime.now();

    final location = locationAsync.valueOrNull ?? UserLocation.fallback;
    final permissionMissing =
        locationAsync.valueOrNull?.status == LocationStatus.denied ||
        locationAsync.valueOrNull?.status == LocationStatus.deniedForever;
    final showsBottomCard =
        permissionMissing || _outOfRange != null || nearest != null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncMarkers(giftboxes, now);
    });

    // Snap to the user once the first real fix lands.
    if (!_followedUser && locationAsync.hasValue && _controller != null) {
      _followedUser = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _recenter(location));
    }

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = Size(constraints.maxWidth, constraints.maxHeight);
          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: LatLng(location.latitude, location.longitude),
                  zoom: _zoom,
                ),
                style: brightness == Brightness.dark
                    ? MapStyles.dark
                    : MapStyles.light,
                onMapCreated: (controller) => _controller = controller,
                // While the ring is open its own scrim takes the taps; this is
                // the plain case.
                onTap: (_) => _closeRing(),
                // North-up and flat. The overlays are positioned by projecting
                // coordinates onto the screen, and that projection assumes both.
                rotateGesturesEnabled: false,
                tiltGesturesEnabled: false,
                onCameraMove: (position) {
                  _camera = position;
                  // Only worth a rebuild when something is pinned to the map.
                  if (_openCluster != null || _clusters.any((c) => c.isHot)) {
                    setState(() {});
                  }
                },
                // Zoom is read when the gesture settles: reacting to every frame
                // of a pinch would regroup every pin mid-gesture.
                onCameraIdle: () async {
                  final zoom = await _controller?.getZoomLevel();
                  if (zoom == null || !mounted) return;

                  final changesDetail =
                      MarkerDetail.forZoom(zoom) != MarkerDetail.forZoom(_zoom);
                  final moved = (zoom - _zoom).abs() > 0.01;
                  _zoom = zoom;

                  // Grouping is decided in screen pixels, so any zoom at all can
                  // merge or split a group.
                  if (changesDetail || moved) {
                    _markerSignature = '';
                    setState(() {});
                  }
                },
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
                padding: _mapPadding,
                circles: {
                  Circle(
                    circleId: const CircleId('access-radius'),
                    center: LatLng(location.latitude, location.longitude),
                    radius: radius.toDouble(),
                    fillColor: palette.radiusFill,
                    strokeColor: palette.radiusStroke,
                    strokeWidth: 1,
                  ),
                },
                markers: {
                  if (_userDot != null && locationAsync.hasValue)
                    Marker(
                      markerId: const MarkerId('me'),
                      position: LatLng(location.latitude, location.longitude),
                      icon: _userDot!,
                      anchor: const Offset(0.5, 0.5),
                      // Bottom of the stack: it is scenery, never a target.
                      zIndexInt: 0,
                    ),
                  ..._markers,
                },
              ),

              // Crowded spots burn. Drawn between the map and the controls so
              // the pin sits in the glow rather than behind it.
              for (final cluster in _clusters)
                if (cluster.isHot)
                  () {
                    final anchor = _anchorOf(
                      cluster.latitude,
                      cluster.longitude,
                      viewport,
                    );
                    if (anchor == null) return const SizedBox.shrink();
                    // Sized against the pin rather than fixed, so it
                    // shrinks with the pins when the map zooms out.
                    final pin = MarkerIconFactory.clusterSizeFor(
                      MarkerDetail.forZoom(_zoom),
                    );
                    final size = pin * 1.15;

                    // The overlay sits above the map and the pins live
                    // inside it, so the flame cannot be layered underneath
                    // them. It is placed instead: the base rests just under
                    // the pin's crown and the rest rises past it, which
                    // reads as burning behind rather than covering.
                    const overlap = 6.0;
                    return Positioned(
                      left: anchor.dx - size / 2,
                      top: anchor.dy - pin / 2 - size + overlap,
                      child: HotspotFlame(
                        size: size,
                        seed: cluster.id.hashCode,
                      ),
                    );
                  }(),

              _TopBar(
                // Lit while there is something waiting. A daily reward nobody
                // is told about is a daily reward nobody takes.
                hasReward:
                    ref.watch(dailyRewardsProvider).valueOrNull?.hasClaim ??
                    false,
                onRewards: () => context.push(AppRoutes.dailyRewards),
                isPremium: ref.watch(isPremiumProvider),
                onPremium: () => context.push(AppRoutes.premium),
                onRefresh: _refresh,
                refreshing: _refreshing,
                hasFriendRequests:
                    ref.watch(friendRequestsProvider).valueOrNull?.isNotEmpty ??
                    false,
                onFriends: () => context.push(AppRoutes.friends),
                onMenu: () => context.push(AppRoutes.settings),
                unreadNotifications: ref.watch(
                  unreadNotificationCountProvider,
                ),
                onNotifications: () => context.push(AppRoutes.notifications),
              ),

              Positioned(
                right: AppSpacing.lg,
                bottom: showsBottomCard ? 190 : 110,
                child: CircleIconButton(
                  icon: Icons.my_location,
                  tooltip: l10n.myLocation,
                  onPressed: () async {
                    ref.invalidate(currentLocationProvider);
                    await _recenter(location);
                  },
                ),
              ),

              if (permissionMissing)
                _LocationPermissionSheet(
                  onGrant: () async {
                    final controller = ref.read(
                      locationPermissionControllerProvider.notifier,
                    );
                    if (locationAsync.valueOrNull!.status ==
                        LocationStatus.denied) {
                      await controller.request();
                    } else {
                      await controller.openSettings();
                      await controller.refresh();
                    }
                    ref.invalidate(currentLocationProvider);
                  },
                )
              else if (_outOfRange != null)
                _OutOfRangeCard(
                  giftbox: _outOfRange!,
                  radiusMeters: radius,
                  onClose: () => setState(() => _outOfRange = null),
                )
              else if (nearest != null)
                _NearbyBanner(
                  giftbox: nearest,
                  now: now,
                  onTap: () => context.push(AppRoutes.giftbox(nearest.id)),
                ),

              if (_openCluster != null)
                () {
                  final cluster = _openCluster!;
                  final anchor = _anchorOf(
                    cluster.latitude,
                    cluster.longitude,
                    viewport,
                  );
                  if (anchor == null) return const SizedBox.shrink();

                  return Positioned.fill(
                    child: GiftboxRing(
                      // Keyed on the membership so reopening a changed group
                      // replays the animation rather than jumping.
                      key: ValueKey(cluster.id),
                      cluster: cluster,
                      anchor: anchor,
                      now: now,
                      onSelect: _onMarkerTap,
                      onDismiss: _closeRing,
                    ),
                  );
                }(),
            ],
          );
        },
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.hasReward,
    required this.onRewards,
    required this.isPremium,
    required this.onPremium,
    required this.onMenu,
    required this.onNotifications,
    required this.onFriends,
    required this.onRefresh,
    required this.refreshing,
    required this.hasFriendRequests,
    required this.unreadNotifications,
  });

  final bool hasReward;
  final VoidCallback onRewards;
  final bool isPremium;
  final VoidCallback onPremium;
  final VoidCallback onMenu;
  final VoidCallback onNotifications;
  final VoidCallback onFriends;
  final VoidCallback onRefresh;
  final bool refreshing;
  final bool hasFriendRequests;

  /// How many are waiting behind the bell. Zero lights nothing.
  final int unreadNotifications;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        // Stacked rather than placed as a third item in the row, so the entry
        // is centred on the screen rather than centred on whatever the two
        // groups of buttons leave over. They are the same width today; the day
        // one of them gains a button, this stays where it is.
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.menu,
                      tooltip: l10n.settings,
                      onPressed: onMenu,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    // Beside the menu rather than floating over the map: the
                    // map itself is the content, and a control sitting on it
                    // hides a Giftbox somewhere.
                    CircleIconButton(
                      icon: Icons.refresh,
                      tooltip: l10n.refresh,
                      busy: refreshing,
                      onPressed: onRefresh,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    CircleIconButton(
                      icon: Icons.card_giftcard,
                      tooltip: l10n.dailyRewards,
                      badge: hasReward,
                      onPressed: onRewards,
                    ),
                  ],
                ),
                Row(
                  children: [
                    // Beside the bell rather than buried in the profile tab:
                    // adding people belongs where the people are.
                    CircleIconButton(
                      icon: Icons.person_add_alt,
                      tooltip: l10n.friendsTitle,
                      // Lit while requests wait. Fed by the socket, the map's
                      // own timer and the manual refresh, so it never depends
                      // on the friends screen having been opened.
                      badge: hasFriendRequests,
                      onPressed: onFriends,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    CircleIconButton(
                      icon: Icons.notifications_none,
                      tooltip: l10n.notifications,
                      // Was lit unconditionally, which taught the eye to
                      // ignore it. A badge that is always on says nothing.
                      badge: unreadNotifications > 0,
                      onPressed: onNotifications,
                    ),
                  ],
                ),
              ],
            ),

            // Kept clear of the buttons on the narrowest phone rather than
            // allowed to slide underneath them.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth:
                    MediaQuery.sizeOf(context).width - _sideRoom,
              ),
              child: PremiumMapEntry(
                isPremium: isPremium,
                onTap: onPremium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What the two pairs of buttons take, plus the page margins and a gap.
  ///
  /// Written down rather than measured: measuring would mean a second layout
  /// pass every frame the map moves, to arrive at a number that only changes
  /// when somebody edits this file.
  static const double _sideRoom =
      2 * (3 * 44 + 2 * AppSpacing.sm + AppSpacing.lg) + 24;
}

class _NearbyBanner extends StatelessWidget {
  const _NearbyBanner({
    required this.giftbox,
    required this.now,
    required this.onTap,
  });

  final Giftbox giftbox;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);
    final progress = Countdown.progress(
      createdAt: giftbox.createdAt,
      expiresAt: giftbox.expiresAt,
      now: now,
    );

    return Positioned(
      left: AppSpacing.lg,
      right: AppSpacing.lg,
      bottom: 96,
      child: PageWidth(
        alignment: Alignment.center,
        child: SurfaceCard(
          onTap: onTap,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              GiftboxCountdownMark(progress: progress, size: 46),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.nearbyBannerTitle,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.nearbyBannerDistance(Formatters.distance(giftbox.distanceMeters))}'
                      '  ·  '
                      '${l10n.timeLeft(Formatters.remaining(giftbox.expiresAt.difference(now), locale))}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: palette.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown in place of the nearby banner when the user taps a Giftbox they are
/// not close enough to open. It states the two numbers that matter: how far it
/// is, and how far they are allowed to reach.
class _OutOfRangeCard extends ConsumerWidget {
  const _OutOfRangeCard({
    required this.giftbox,
    required this.radiusMeters,
    required this.onClose,
  });

  final Giftbox giftbox;
  final int radiusMeters;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    // The map reaches as far as a subscription does, so anything with a pin on
    // it is something premium could open. Offered only to somebody who has not
    // already paid — a premium reader standing too far away needs to walk, and
    // being sold something they own would read as a bug.
    final offerPremium =
        !ref.watch(isPremiumProvider) &&
        giftbox.distanceMeters <= AccessRadius.premium;

    return Positioned(
      left: AppSpacing.lg,
      right: AppSpacing.lg,
      bottom: 96,
      child: PageWidth(
        alignment: Alignment.center,
        child: SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Center(
                  child: Icon(
                    Icons.lock_outline,
                    size: 22,
                    color: palette.mutedText,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.tooFar,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          Formatters.distance(giftbox.distanceMeters),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: palette.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.tooFarBody(
                        Formatters.distance(giftbox.distanceMeters),
                        Formatters.distance(radiusMeters),
                      ),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Icon(
                          Icons.directions_walk,
                          size: 14,
                          color: palette.mutedText,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.getCloser,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: palette.mutedText),
                        ),
                      ],
                    ),
                    // Walking stays the first suggestion. This is the second
                    // one, and it is a line rather than a button because the
                    // card is an answer to "why can I not open this", not a
                    // place to sell from.
                    if (offerPremium) ...[
                      const SizedBox(height: AppSpacing.sm),
                      InkWell(
                        onTap: () => context.push(AppRoutes.premium),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.lock_open_outlined,
                                size: 14,
                                color: AppColors.premium,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  l10n.unlockWithPremium(
                                    Formatters.distance(AccessRadius.premium),
                                  ),
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: AppColors.premium,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.arrow_forward_ios,
                                size: 10,
                                color: AppColors.premium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, size: 18, color: palette.mutedText),
                tooltip: l10n.closeViewer,
                onPressed: onClose,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationPermissionSheet extends StatelessWidget {
  const _LocationPermissionSheet({required this.onGrant});

  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Positioned(
      left: AppSpacing.lg,
      right: AppSpacing.lg,
      bottom: 96,
      child: PageWidth(
        alignment: Alignment.center,
        child: SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.location_on_outlined, color: palette.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.locationPermissionTitle,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.locationPermissionBody,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onGrant,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: Text(l10n.grantPermission),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
