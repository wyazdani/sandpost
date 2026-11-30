import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class DateTimeUtils {
  static String localizeDateTime({
    required BuildContext context,
    DateTime? dateTime,
  }) {
    if (dateTime == null) return '';
    // The API sends UTC timestamps; show them in the viewer's local time zone.
    final DateTime local = dateTime.toLocal();
    String locale = Localizations.localeOf(context).languageCode;
    String date = DateFormat.yMMMd(locale).format(local);
    String time = DateFormat.jm(locale).format(local);
    Duration difference = DateTime.now().difference(local);
    String relativeTime = _getRelativeTime(difference);
    return '$date, $time ($relativeTime)';
  }

  static String _getRelativeTime(Duration difference) {
    if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'just now';
    }
  }
}
