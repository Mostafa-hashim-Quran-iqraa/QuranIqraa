import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../library/adhkar.dart';
import 'phone_widgets.dart';

/// The reminders of the adhkar. Null until the phone answers.
class RemindersCubit extends Cubit<AdhkarReminders?> {
  RemindersCubit(this._phone) : super(null);

  final PhoneWidgets _phone;

  Future<void> load() async {
    try {
      final reminders = await _phone.adhkarReminders();
      if (!isClosed) emit(reminders);
    } on PlatformException {
      // As it was.
    }
  }

  /// [minutes] after midnight, or null for none. The phone asks the reader
  /// first whether the app may notify.
  Future<void> set(DayPart part, int? minutes) async {
    try {
      await _phone.setAdhkarReminder(part, minutes);
      if (minutes != null) await _phone.askNotifications();
    } on PlatformException {
      // What the phone has is shown.
    }
    await load();
  }

  Future<void> openSettings() => _phone.openNotificationSettings();
}
