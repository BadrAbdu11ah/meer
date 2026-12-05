import 'package:flutter/material.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/core/routes/chat_route_arguments.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> openChatForOrder(
  BuildContext context, {
  required int? orderId,
}) async {
  if (orderId == null || orderId <= 0) {
    _showChatNavigationError(context, 'تعذر تحديد الطلب المرتبط بالمحادثة.');
    return;
  }

  final result = await sl<CurrentUserProfileStore>().getOrLoadProfile();
  if (!context.mounted) return;

  result.fold(
    (failure) => _showChatNavigationError(context, failure.message),
    (profile) {
      final profileId = profile.id;
      if (profileId == null || profileId <= 0) {
        _showChatNavigationError(
          context,
          'تعذر تحديد ملف المستخدم لفتح المحادثة.',
        );
        return;
      }

      Navigator.of(context).pushNamed(
        AppRoute.chatScreen,
        arguments: ChatRouteArguments(
          orderId: orderId,
          currentUserProfileId: profileId,
        ),
      );
    },
  );
}

void _showChatNavigationError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
