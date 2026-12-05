/// STATIC PLACEHOLDER DATA for the driver screens.
///
/// These values come from the driver design spec. There is no table or
/// column for them in the StudyRide database, so they are shown as static
/// placeholders (user's decision, 29 Oct 2026).
///
/// 22 Nov 2026: removed the licence, both checklists, ETA, on-time rate,
/// km and safety score. ETA / on-time / hours are now real; the rest was
/// removed from the app.
///
/// Everything that HAS a real column (name, schedules, bus, stops,
/// trips, passengers, rating ...) must come from the API, not from here.
class DriverPlaceholders {
  DriverPlaceholders._();

  // Driver identity
  static const String department = 'Transport & Logistics';

  // Assigned bus
  static const String busYear = '2021';
  static const String fuelType = 'Diesel (Euro 5)';
  static const String lastServiced = '28 Aug 2026';
  static const String nextServiceDue = '28 Nov 2026';

  // Assigned route
  static const String frequency = '30 min';

  /// Driver notes: (text, isUrgent).
  static const List<(String, bool)> driverNotes = [
    ('Road works near Gambang R&R. Expect delays of 5 to 10 minutes.', true),
    ('Slow traffic light at the Hostel B junction.', false),
    ('Allow additional boarding time at Hostel A.', false),
  ];
}
