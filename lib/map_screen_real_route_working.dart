import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async';
import 'dart:math' as math;
import 'config.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final List<Map<String, dynamic>> stopPoints = [
    {"name": "Fort Liberty", "point": LatLng(35.0527, -78.8784)},
    {"name": "Asheville", "point": LatLng(35.5951, -82.5515)},
    {"name": "Louisville", "point": LatLng(38.2527, -85.7585)},
    {"name": "St. Louis", "point": LatLng(38.6270, -90.1994)},
    {"name": "Kansas City", "point": LatLng(39.0997, -94.5786)},
    {"name": "Denver", "point": LatLng(39.7392, -104.9903)},
    {"name": "Boise", "point": LatLng(43.6150, -116.2023)},
    {"name": "JBLM", "point": LatLng(47.1120, -122.5580)},
  ];

  LatLng currentPosition = const LatLng(35.0527, -78.8784);
  double carRotation = 0;
  int currentStopIndex = 0;

  Timer? movementTimer;
  bool isMoving = false;
  final MapController mapController = MapController();
  List<LatLng> routePoints = [];

  @override
void initState() {
  super.initState();
  fetchRoute();
}
Future<void> fetchRoute() async {
  final start = stopPoints.first["point"] as LatLng;
  final end = stopPoints.last["point"] as LatLng;

  final url =
      "https://api.mapbox.com/directions/v5/mapbox/driving/"
      "${start.longitude},${start.latitude};${end.longitude},${end.latitude}"
      "?geometries=geojson&access_token=$MAPBOX_TOKEN";

  final response = await http.get(Uri.parse(url));

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);

    final coords = data["routes"][0]["geometry"]["coordinates"];

    setState(() {
      routePoints = coords
          .map<LatLng>((coord) => LatLng(coord[1], coord[0]))
          .toList();
    });
  } else {
    print("Route fetch failed");
  }
}

  int animationStep = 0;
  LatLng? animationStart;
  LatLng? animationEnd;
  int routeIndex = 0;

  double calculateBearing(LatLng start, LatLng end) {
    final lat1 = start.latitude * math.pi / 180;
    final lat2 = end.latitude * math.pi / 180;
    final dLng = (end.longitude - start.longitude) * math.pi / 180;

    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);

    return math.atan2(y, x);
  }

  double getDistanceMiles(LatLng start, LatLng end) {
    const earthRadiusMiles = 3958.8;

    final lat1 = start.latitude * math.pi / 180;
    final lat2 = end.latitude * math.pi / 180;
    final dLat = (end.latitude - start.latitude) * math.pi / 180;
    final dLng = (end.longitude - start.longitude) * math.pi / 180;

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadiusMiles * c;
  }

  String getDistanceText() {
    final nextIndex = (currentStopIndex + 1) % stopPoints.length;
final nextPoint = stopPoints[nextIndex]["point"] as LatLng;
    final miles = getDistanceMiles(currentPosition, nextPoint);

    if (miles < 1) {
      return "${(miles * 5280).round()} ft";
    }

    return "${miles.round()} mi";
  }

  String getETAText() {
    final nextIndex = (currentStopIndex + 1) % stopPoints.length;
final nextPoint = stopPoints[nextIndex]["point"] as LatLng;
    final miles = getDistanceMiles(currentPosition, nextPoint);

    const speedMph = 65;
    final hours = miles / speedMph;
    final totalMinutes = (hours * 60).round();

    if (totalMinutes < 60) {
      return "$totalMinutes min";
    }

    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;

    return "${h}h ${m}m";
  }

  String getDirectionText() {
    if (currentStopIndex == 0) return "Starting route";

    final degrees = carRotation * 180 / math.pi;

    if (degrees > 25) {
      return "Turn right ahead";
    } else if (degrees < -25) {
      return "Turn left ahead";
    } else {
      return "Continue straight";
    }
  }

  IconData getDirectionIcon() {
    if (currentStopIndex == 0) return Icons.flag;

    final degrees = carRotation * 180 / math.pi;

    if (degrees > 25) {
      return Icons.turn_right;
    } else if (degrees < -25) {
      return Icons.turn_left;
    } else {
      return Icons.arrow_upward;
    }
  }

  void toggleMovement() {
    if (isMoving) {
      movementTimer?.cancel();
      setState(() {
        isMoving = false;
      });
      return;
    }

    setState(() {
      isMoving = true;
      
      routeIndex = 0;
animationStart = routePoints[0];
animationEnd = routePoints[1];
animationStep = 0;
    });

    movementTimer = Timer.periodic(
      const Duration(milliseconds: 60),
      (timer) {
        if (animationStart == null || animationEnd == null) return;

        animationStep++;
  

        final turnSharpness = (carRotation.abs()).clamp(0, 1);

// Lower divisor = faster movement
final speedFactor = 60 - (turnSharpness * 30);

// Progress increases faster on straight, slower on turns
final progress = (animationStep / speedFactor).clamp(0.0, 1.0);
      if (progress >= 1.0) {
  routeIndex++;

  if (routeIndex >= routePoints.length - 1) {
    movementTimer?.cancel();
    setState(() {
      isMoving = false;
    });
    return;
  }

  animationStart = routePoints[routeIndex];
  animationEnd = routePoints[routeIndex + 1];
  animationStep = 0;
}

        final lat = animationStart!.latitude +
            (animationEnd!.latitude - animationStart!.latitude) * progress;

        final lng = animationStart!.longitude +
            (animationEnd!.longitude - animationStart!.longitude) * progress;

        carRotation = calculateBearing(animationStart!, animationEnd!);

        final offsetDistance = 0.001;

        final offsetLat =
            offsetDistance * math.cos(carRotation);

        final offsetLng =
            offsetDistance * math.sin(carRotation);

        setState(() {
          currentPosition = LatLng(lat, lng);
        });

        final cameraTarget = LatLng(
          currentPosition.latitude + offsetLat,
          currentPosition.longitude + offsetLng,
        );

        final currentCenter = mapController.camera.center;

        final smoothedLat =
            (currentCenter.latitude * 0.85) + (cameraTarget.latitude * 0.15);

        final smoothedLng =
            (currentCenter.longitude * 0.85) + (cameraTarget.longitude * 0.15);

        final smoothedPosition = LatLng(smoothedLat, smoothedLng);

        mapController.moveAndRotate(
          smoothedPosition,
          mapController.camera.zoom,
          carRotation,
        );

        if (animationStep >= 60) {
  animationStart = currentPosition;

  if (currentStopIndex < stopPoints.length - 1) {
    currentStopIndex++;
  } else {
    currentStopIndex = 0;
  }

  animationEnd = stopPoints[currentStopIndex]["point"] as LatLng;
  animationStep = 0;
}
      },
    );
  }

  Widget quickButton(IconData icon, String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: () {
        if (onTap != null) {
          onTap();
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blueAccent.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCameraFit: CameraFit.bounds(
                bounds: LatLngBounds(
                  LatLng(35.0527, -78.8784),
                  LatLng(47.112, -122.558),
                ),
                padding: const EdgeInsets.all(50),
              ),
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/navigation-day-v1/tiles/256/{z}/{x}/{y}@2x?access_token=$MAPBOX_TOKEN',
                userAgentPackageName: 'com.example.pcs_me_app',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: routePoints.isNotEmpty
    ? routePoints
    : stopPoints
        .map((stop) => stop["point"] as LatLng)
        .toList(),
                    strokeWidth: 14,
                    color: Colors.blue.withValues(alpha: 0.2),
                  ),
                  Polyline(
                    points: routePoints.isNotEmpty
    ? routePoints
    : stopPoints
        .map((stop) => stop["point"] as LatLng)
        .toList(),
                    strokeWidth: 12,
                    color: Colors.blueAccent,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  ...stopPoints.map((stop) {
                    final point = stop["point"] as LatLng;

                    return Marker(
                      point: point,
                      width: 60,
                      height: 60,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            stop == stopPoints.first
                                ? "START"
                                : stop == stopPoints.last
                                    ? "END"
                                    : "STOP",
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.location_pin,
                              color: Colors.blue,
                              size: 24,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  Marker(
                    point: currentPosition,
                    width: 80,
                    height: 80,
                    child: Transform.rotate(
                      angle: carRotation,
                      child: const Icon(
                        Icons.navigation,
                        color: Colors.redAccent,
                        size: 70,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),



          Positioned(
            top: 18,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white24),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 28,
                    spreadRadius: 6,
                    color: Colors.blueAccent.withValues(alpha: 0.7),
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.greenAccent),
                    ),
                    child: Icon(
                      getDirectionIcon(),
                      color: Colors.greenAccent,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          getDirectionText(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${getDistanceText()} • ${getETAText()} • ${(stopPoints[currentStopIndex]["name"] as String)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.blueAccent),
                    ),
                    child: const Text(
                      'DRIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            bottom: 24,
            left: 40,
            right: 40,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  quickButton(Icons.navigation, "Drive", onTap: toggleMovement),
                  quickButton(Icons.local_gas_station, "Fuel"),
                  quickButton(Icons.hotel, "Lodging"),
                  quickButton(Icons.restaurant, "Food"),
                  quickButton(Icons.cloud, "Weather"),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}