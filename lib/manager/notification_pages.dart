import 'dart:async';
import 'package:foap/api_handler/apis/club_api.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/model/club_model.dart';
import 'package:foap/screens/club/club_detail.dart';
import 'package:foap/screens/club/club_join_requests.dart';
import 'package:foap/screens/post/single_post_detail.dart';
import 'package:foap/screens/profile/friends_screen.dart';
import 'package:foap/screens/profile/other_user_profile.dart';
import 'package:foap/screens/profile/relations_screen.dart';
import 'package:foap/screens/wallet/coin_history.dart';
import 'package:foap/screens/wallet/creator_earnings.dart';
import 'package:foap/screens/settings_menu/promo_credits/promo_credits_screen.dart';

/// The exact page a notification of [type] should open.
/// null = no special page (caller falls back to its own default).
Future<Widget?> notificationPageFor(int type, int ref) async {
  switch (type) {
    case 15: // new friend / follow request -> Requests tab, confirm from there
      return const FriendsScreen(initialTab: 0);
    case 80: // a friend commented on a public post
      return ref > 0 ? SinglePostDetail(postId: ref) : null;
    case 81: // people you may know -> their profile
      return ref > 0 ? OtherUserProfile(userId: ref) : null;
    case 16: // request accepted -> that person's profile
      return ref > 0 ? OtherUserProfile(userId: ref) : null;
    case 8: // gift received
    case 17: // timeline gift received
    case 24: // coins received
      return const CoinHistoryScreen();
    case 70: // monetization / creator programme (weekly progress, payouts)
      return const CreatorEarningsScreen();
    case 71: // promo credits
      return const PromoCreditsScreen();
    case 13: // relationship invitation
      return const RelationsScreen();
    case 11: // club invitation
    case 12: // club join request (club owner)
      if (ref <= 0) return null;
      final ClubModel? club = await _club(ref);
      if (club == null) return null;
      if (type == 12) return ClubJoinRequests(club: club);
      return ClubDetail(
          club: club, needRefreshCallback: () {}, deleteCallback: (_) {});
    default:
      return null;
  }
}

Future<ClubModel?> _club(int clubId) async {
  final c = Completer<ClubModel?>();
  try {
    await ClubApi.getClubDetail(
        clubId: clubId, resultCallback: (club) => c.complete(club));
  } catch (_) {}
  if (!c.isCompleted) c.complete(null);
  return c.future.timeout(const Duration(seconds: 15), onTimeout: () => null);
}
