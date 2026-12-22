import 'package:latlong2/latlong.dart';

class LiveStopModel {
  final int busRouteId;
  final String name;
  final double? latitude;
  final double? longitude;

  LiveStopModel({
    required this.busRouteId,
    required this.name,
    this.latitude,
    this.longitude,
  });

  factory LiveStopModel.fromJson(Map<String, dynamic> json) {
    return LiveStopModel(
      busRouteId: int.tryParse(json['BusRouteID'].toString()) ?? 0,
      name: json['RouteName']?.toString() ?? 'Unnamed Stop',
      latitude: double.tryParse(json['Latitude'].toString()),
      longitude: double.tryParse(json['Longitude'].toString()),
    );
  }

  LatLng? get position => latitude != null && longitude != null
      ? LatLng(latitude!, longitude!)
      : null;
}

class LiveBusModel {
  final int operationId;
  final int scheduleId;
  final String scheduleName;
  final String? busPlateNo;
  final int capacity;
  final int passengers;
  final int seatsAvailable;

  final double? latitude;
  final double? longitude;
  final int? secondsSinceUpdate;
  final bool isLive;
  final String? currentStop;
  final int currentIndex;
  final List<LiveStopModel> stops;

  /// Road-following line from the API (OSRM), may be empty.
  final List<LatLng> path;
  final bool isCheckedIn;
  final int? myCheckInId;

  LiveBusModel({
    required this.operationId,
    required this.scheduleId,
    required this.scheduleName,
    this.busPlateNo,
    required this.capacity,
    required this.passengers,
    required this.seatsAvailable,
    this.latitude,
    this.longitude,
    this.secondsSinceUpdate,
    required this.isLive,
    this.currentStop,
    required this.currentIndex,
    required this.stops,
    this.path = const [],
    this.isCheckedIn = false,
    this.myCheckInId,
  });

  factory LiveBusModel.fromJson(Map<String, dynamic> json) {
    final stopList = json['Stops'] as List<dynamic>? ?? [];
    final pathList = json['Path'] is List ? json['Path'] as List : [];

    return LiveBusModel(
      operationId: int.tryParse(json['OperationID'].toString()) ?? 0,
      scheduleId: int.tryParse(json['ScheduleID'].toString()) ?? 0,
      scheduleName: json['ScheduleName']?.toString() ?? 'Unnamed Route',
      busPlateNo: json['BusPlateNo']?.toString(),
      capacity: int.tryParse(json['Capacity'].toString()) ?? 0,
      passengers: int.tryParse(json['Passengers'].toString()) ?? 0,
      seatsAvailable: int.tryParse(json['SeatsAvailable'].toString()) ?? 0,
      latitude: double.tryParse(json['Latitude'].toString()),
      longitude: double.tryParse(json['Longitude'].toString()),
      secondsSinceUpdate: int.tryParse(json['SecondsSinceUpdate'].toString()),
      isLive: json['IsLive'] == true,
      currentStop: json['CurrentStop']?.toString(),
      currentIndex: int.tryParse(json['CurrentIndex'].toString()) ?? 0,
      stops: stopList
          .map((item) => LiveStopModel.fromJson(item as Map<String, dynamic>))
          .toList(),
      path: [
        for (final p in pathList)
          if (p is List && p.length >= 2)
            LatLng(
              double.tryParse('${p[0]}') ?? 0,
              double.tryParse('${p[1]}') ?? 0,
            ),
      ],
      isCheckedIn: json['IsCheckedIn'] == true,
      myCheckInId: int.tryParse(json['MyCheckInID'].toString()),
    );
  }

  LatLng? get position => latitude != null && longitude != null
      ? LatLng(latitude!, longitude!)
      : null;

  /// Line to draw: the road path, or straight lines between the stops
  /// when the server couldn't get one.
  List<LatLng> get routeLine {
    if (path.length >= 2) return path;
    return [
      for (final stop in stops)
        if (stop.position != null) stop.position!,
    ];
  }

  LiveStopModel? get currentStopModel =>
      currentIndex >= 0 && currentIndex < stops.length
          ? stops[currentIndex]
          : null;

  LiveStopModel? get nextStopModel =>
      currentIndex + 1 < stops.length ? stops[currentIndex + 1] : null;

  /// The trip's bus plate (no R05 / B01 codes any more).
  String get plateLabel =>
      (busPlateNo == null || busPlateNo!.isEmpty) ? 'Bus' : busPlateNo!;

  /// Capacity 0 = no seat limit (open seating).
  bool get hasSeatLimit => capacity > 0;

  /// Only true for a bus with a seat limit that is full.
  bool get isFull => hasSeatLimit && seatsAvailable <= 0;

  LatLng? get firstStopPosition {
    for (final stop in stops) {
      if (stop.position != null) {
        return stop.position;
      }
    }
    return null;
  }

  String get updatedLabel {
    final seconds = secondsSinceUpdate;
    if (seconds == null || position == null) {
      return 'Waiting for GPS';
    }
    if (seconds < 60) {
      return 'Updated ${seconds}s ago';
    }
    if (seconds < 3600) {
      return 'Updated ${seconds ~/ 60} min ago';
    }
    return 'Updated over an hour ago';
  }
}
