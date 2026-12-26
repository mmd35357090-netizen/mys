import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';

/// Who can see a post: 1 = public, 2 = friends (people who follow each other), 3 = only me.
class PostAudience {
  static const int public = 1;
  static const int friends = 2;
  static const int onlyMe = 3;

  static IconData icon(int audience) {
    if (audience == friends) return Icons.people_alt_rounded;
    if (audience == onlyMe) return Icons.lock_rounded;
    return Icons.public_rounded;
  }

  static String label(int audience) {
    if (audience == friends) return 'Friends';
    if (audience == onlyMe) return 'Only me';
    return 'Public';
  }

  static void showPicker(
      {required BuildContext context,
      required int current,
      required void Function(int) onSelected}) {
    Widget option(BuildContext ctx, int value, String title, String subtitle) {
      final bool selected = current == value;
      return InkWell(
        onTap: () {
          Navigator.of(ctx).pop();
          onSelected(value);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                    color: AppColorConstants.themeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14)),
                child: Icon(icon(value),
                    size: 24, color: AppColorConstants.themeColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BodyLargeText(title, weight: TextWeight.bold),
                  const SizedBox(height: 2),
                  BodyMediumText(subtitle),
                ],
              )),
              if (selected)
                Icon(Icons.check_circle_rounded,
                    color: AppColorConstants.themeColor),
            ],
          ),
        ),
      );
    }

    showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          return Container(
            decoration: BoxDecoration(
                color: AppColorConstants.backgroundColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28))),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 4,
                    width: 44,
                    decoration: BoxDecoration(
                        color: AppColorConstants.dividerColor,
                        borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(height: 16),
                  BodyLargeText('Who can see your post?',
                      weight: TextWeight.bold),
                  const SizedBox(height: 8),
                  option(ctx, public, 'Public', 'Anyone on Connect to Friends'),
                  option(ctx, friends, 'Friends',
                      'Only people you follow and who follow you back'),
                  option(ctx, onlyMe, 'Only me', 'Just you'),
                ],
              ),
            ),
          );
        });
  }
}
