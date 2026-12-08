import 'package:flutter/material.dart';
import '../../features/home/view/home_page.dart';
import '../utils/logger.dart';
import 'date_time_helper.dart';

/// Centralized navigation handler for selecting date logs.
/// Guarantees that every historical log is a pushed route with identical UI/UX,
/// and selecting TODAY pops back to the root dashboard without stacking routes.
void navigateToDateLog(BuildContext context, DateTime selectedDate) {
  final isToday = DateTimeHelper.isSameDate(selectedDate, DateTime.now());
  final canPop = Navigator.canPop(context);

  if (isToday) {
    if (canPop) {
      AppLogger.d('navigateToDateLog: Selected TODAY. Cleaning stack with Navigator.popUntil(route.isFirst)');
      Navigator.popUntil(context, (route) => route.isFirst);
    }
    return;
  }

  final dateStr = '${selectedDate.year}-${selectedDate.month}-${selectedDate.day}';
  final routeName = 'HomePanel($dateStr)';
  final newRoute = MaterialPageRoute(
    settings: RouteSettings(name: routeName),
    builder: (context) => HomePanel(
      pageDateTime: selectedDate,
      isOldPage: true,
    ),
  );

  final ModalRoute<dynamic>? currentRoute = ModalRoute.of(context);
  final isCurrentRouteHomePanel = currentRoute?.settings.name?.startsWith('HomePanel') ?? false;

  if (canPop && isCurrentRouteHomePanel) {
    AppLogger.d('navigateToDateLog: Replacing active HomePanel route with $dateStr');
    Navigator.pushReplacement(context, newRoute);
  } else {
    AppLogger.d('navigateToDateLog: Pushing HomePanel route for $dateStr');
    Navigator.push(context, newRoute);
  }
}
