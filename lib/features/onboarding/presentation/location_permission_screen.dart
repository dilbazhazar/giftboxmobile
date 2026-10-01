import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/location/location_permission_controller.dart';
import '../../../core/location/location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Asks for location once, in context, with the reason stated — instead of
/// letting the system dialog appear unannounced over the map.
class LocationPermissionScreen extends ConsumerStatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  ConsumerState<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState
    extends ConsumerState<LocationPermissionScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from the OS settings screen: re-read what the user changed.
    // `openAppSettings` returns as soon as the intent fires, so this is the
    // only reliable moment to check.
    if (state == AppLifecycleState.resumed) {
      ref.read(locationPermissionControllerProvider.notifier).refresh();
      ref.invalidate(currentLocationProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final permission = ref.watch(locationPermissionControllerProvider);
    final controller = ref.read(locationPermissionControllerProvider.notifier);

    // A permanent denial or a disabled location service cannot be undone from
    // inside the app, so the button has to hand over to the OS settings.
    final needsSettings = permission.needsSettings;

    final hint = permission.status == LocationStatus.serviceDisabled
        ? l10n.locationServiceDisabled
        : needsSettings
        ? l10n.locationDeniedForever
        : null;

    return Scaffold(
      body: SafeArea(
        child: PageWidth(
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Column(
              children: [
                const Spacer(flex: 2),
                const _PermissionArt(),
                const Spacer(),
                Text(
                  l10n.locationPermissionTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.locationPermissionBody,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: palette.mutedText),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 15,
                      color: palette.mutedText,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.locationPermissionPrivacy,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
                if (hint != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: palette.radiusFill,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: palette.radiusStroke),
                    ),
                    child: Column(
                      children: [
                        Text(
                          hint,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: palette.primary),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.locationHowToGrant,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: palette.mutedText),
                        ),
                      ],
                    ),
                  ),
                ],
                const Spacer(flex: 2),
                ElevatedButton(
                  onPressed: permission.busy
                      ? null
                      : () async {
                          if (needsSettings) {
                            // Re-checked on resume by the lifecycle observer.
                            await controller.openSettings();
                          } else {
                            await controller.request();
                            ref.invalidate(currentLocationProvider);
                          }
                        },
                  child: permission.busy
                      ? SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.onPrimary,
                          ),
                        )
                      : Text(
                          // "Devam", çünkü bu düğme izni vermiyor — sistem
                          // sorusunu açıyor. İzni veriyormuş gibi
                          // adlandırmak, kararı kullanıcının yerine almış
                          // gibi okunuyor (Guideline 5.1.1(iv), build 41).
                          needsSettings ? l10n.openSettings : l10n.next,
                        ),
                ),
                // Atlama yolu yalnızca izin KALICI olarak reddedilmişken.
                // Sistem sorusu henüz gösterilmemişken bir "şimdilik geç"
                // bırakmak, açıklamayı okuyan kişinin soruya hiç
                // ulaşmamasına izin vermek demek — Apple'ın 5.1.1(iv) ile
                // itiraz ettiği tam olarak bu. Kalıcı retten sonra ise
                // çıkış şart: aksi halde kişi Ayarlar'a mahkûm bir ekranda
                // kilitli kalır.
                if (needsSettings) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: controller.skip,
                    child: Text(
                      l10n.skipForNow,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(color: palette.mutedText),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionArt extends StatelessWidget {
  const _PermissionArt();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: palette.border),
            ),
          ),
          Container(
            width: 148,
            height: 148,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.radiusFill,
              border: Border.all(color: palette.radiusStroke),
            ),
          ),
          Positioned(
            top: 34,
            right: 30,
            child: _Badge(palette: palette, child: const GiftGlyph(size: 20)),
          ),
          Positioned(
            bottom: 40,
            left: 26,
            child: _Badge(palette: palette, child: const GiftGlyph(size: 20)),
          ),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: palette.primary,
              shape: BoxShape.circle,
              border: Border.all(color: palette.background, width: 3),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.palette, required this.child});

  final AppPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: palette.surface,
        shape: BoxShape.circle,
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }
}
