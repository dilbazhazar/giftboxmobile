import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/ad_consent.dart';
import '../data/ad_ids.dart';
import '../data/rewarded_ad_service.dart';

/// What the ad stack actually did, on a device with no debugger attached.
///
/// Reached by holding the ad button, which is not a gesture anybody finds by
/// accident and is the only way to see any of this on a TestFlight build from
/// a Windows machine. Everything here is about this handset's own
/// configuration: which unit was asked, what the two consent questions
/// answered, whether the SDK started, and what the last refusal said.
///
/// It exists because "there is no ad right now" is four different situations
/// wearing the same sentence, and guessing between them has cost more than
/// this screen did.
class AdDiagnostics {
  const AdDiagnostics._();

  static Future<void> show(
    BuildContext context,
    RewardedAdService ads,
  ) async {
    // The advertising identifier is what AdMob's console matches a registered
    // test device against. All zeroes means tracking was refused — and a
    // console registration against zeroes matches nobody, which is why a
    // device that "was added as a test device" still sees live requests.
    var identifier = 'unavailable';
    try {
      identifier = await AppTrackingTransparency.getAdvertisingIdentifier();
      if (identifier.replaceAll(RegExp('[0-]'), '').isEmpty) {
        identifier = '$identifier  ← refused, matches no test device';
      }
    } catch (error) {
      identifier = 'unavailable ($error)';
    }

    if (!context.mounted) return;

    final lines = <String, String>{
      ...AdConsent.instance.report,
      'unit id': AdIds.rewarded,
      if (AdIds.invalidTrafficWarning != null)
        'warning': AdIds.invalidTrafficWarning!,
      'ad id': identifier,
      'last load': ads.lastError ?? 'no error recorded',
      'preloaded': '${ads.isReady}',
    };

    final text = lines.entries.map((e) => '${e.key}: ${e.value}').join('\n');

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reklam tanılama'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in lines.entries) ...[
                Text(
                  entry.key,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.palette.mutedText,
                  ),
                ),
                SelectableText(
                  entry.value,
                  style: const TextStyle(fontSize: 13, height: 1.3),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Kopyala'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }
}
