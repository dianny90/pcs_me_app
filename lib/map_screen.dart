import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async';
import 'dart:math' as math;
import 'config.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_tts/flutter_tts.dart';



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
  double smoothRotation = 0;
  int currentStopIndex = 0;
  int? startTime;
  int cameraTick = 0;

  Timer? movementTimer;
  bool isMoving = false;
  bool showFuel = false;
bool showLodging = false;
bool showFood = false;
String navState = "cruise";
bool hasAnnouncedTurn = false;
final FlutterTts tts = FlutterTts();
  final MapController mapController = MapController();
  List<LatLng> routePoints = [];
  List<Marker> fuelMarkers = [];
  List<Marker> lodgingMarkers = [];
  List<Marker> foodMarkers = [];

  @override
void initState() {
  super.initState();
  fetchRoute();
}
@override
void dispose() {
  movementTimer?.cancel();
  super.dispose();
}
Future<void> fetchRoute() async {
  final start = stopPoints.first["point"] as LatLng;
  final end = stopPoints.last["point"] as LatLng;

  final url =
      "https://api.mapbox.com/directions/v5/mapbox/driving/"
      "${start.longitude},${start.latitude};${end.longitude},${end.latitude}"
      "?overview=full&steps=true&geometries=geojson&access_token=${Config.mapboxToken}";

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
  if (routePoints.length < 3 || routeIndex >= routePoints.length - 2) {
    return "Continue Straight";
  }

  final distanceText = getDistanceToNextTurn();
  double distanceMiles = 99;

if (distanceText.contains("ft")) {
  final feetText = distanceText
      .replaceAll("In ", "")
      .replaceAll(" ft", "");

  final feet = int.tryParse(feetText) ?? 9999;
  distanceMiles = feet / 5280;
} else if (distanceText.contains("mi")) {
  final milesText = distanceText
      .replaceAll("In ", "")
      .replaceAll(" mi", "");

  distanceMiles = double.tryParse(milesText) ?? 99;
} else if (distanceText.contains("Turn now")) {
  distanceMiles = 0;
}

  int turnIndex = routeIndex;

  for (int i = routeIndex; i < routePoints.length - 2; i++) {
    final angle = _calculateTurnAngle(
      routePoints[i],
      routePoints[i + 1],
      routePoints[i + 2],
    );

    if (angle.abs() > 25) {
      turnIndex = i + 1;
      break;
    }
  }

  final angle = _calculateTurnAngle(
    routePoints[turnIndex - 1],
    routePoints[turnIndex],
    routePoints[turnIndex + 1],
  );

 if (distanceMiles < 0.05) {
  if (angle > 20) return "Turn Right Now";
  if (angle < -20) return "Turn Left Now";
}

if (distanceMiles < 0.2) {
  if (angle > 20) return "Turn Right";
  if (angle < -20) return "Turn Left";
}

if (distanceMiles < 0.6) {
  if (angle > 20) return "Prepare to Turn Right";
  if (angle < -20) return "Prepare to Turn Left";
}

  if (angle > 20) return "Turn Right";
  if (angle < -20) return "Turn Left";
  return "Continue Straight";
}

  IconData getDirectionIcon() {
  final text = getDirectionText();

  if (text.contains("Right")) return Icons.turn_right;
  if (text.contains("Left")) return Icons.turn_left;

  return Icons.arrow_upward;
}
double _calculateTurnAngle(LatLng p1, LatLng p2, LatLng p3) {
  final dx1 = p2.longitude - p1.longitude;
  final dy1 = p2.latitude - p1.latitude;

  final dx2 = p3.longitude - p2.longitude;
  final dy2 = p3.latitude - p2.latitude;

  final angle1 = math.atan2(dy1, dx1);
  final angle2 = math.atan2(dy2, dx2);

 return (angle1 - angle2) * (180 / math.pi);
}
Future<void> updateNavState() async {
if (getDistanceToNextTurn().contains("Turn now") && !hasAnnouncedTurn) {
  await tts.speak(getDirectionText());
  hasAnnouncedTurn = true;
}

if (!getDistanceToNextTurn().contains("Turn now")) {
  hasAnnouncedTurn = false;
}
  final distanceText = getDistanceToNextTurn();

  if (distanceText.contains("Turn now")) {
    navState = "immediate";
  } else if (distanceText.contains("ft")) {
    navState = "approach";
  } else {
    navState = "cruise";
  }
}


Color getTurnCardColor() {
  final text = getDistanceToNextTurn();

  if (text.contains("Turn now")) {
    return Colors.green.withValues(alpha: 0.88);
  }

  if (text.contains("ft")) {
    return Colors.orange.withValues(alpha: 0.88);
  }

  return Colors.black.withValues(alpha: 0.82);
}
String getDistanceToNextTurn() {
  if (routePoints.length < 2 || routeIndex >= routePoints.length - 1) {
    return "";
  }

  final current = currentPosition;

  // Always look a few points ahead (NOT just next point)

int turnIndex = routeIndex;

for (int i = routeIndex; i < routePoints.length - 2; i++) {
  final angle = _calculateTurnAngle(
    routePoints[i],
    routePoints[i + 1],
    routePoints[i + 2],
  );

  if (angle.abs() > 25) {
    turnIndex = i + 1;
    break;
  }
}

final target = routePoints[turnIndex];
final distance = getDistanceMiles(current, target);
 

  if (distance < 0.08) {
    return "Turn now";
  } else if (distance < 1.0) {
    return "In ${(distance * 5280).round()} ft";
  } else {
    return "In ${distance.toStringAsFixed(1)} mi";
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

navState = "cruise";
hasAnnouncedTurn = false;
    });
mapController.moveAndRotate(
  routePoints[0],
  13.0,
  carRotation,
);
movementTimer = Timer.periodic(
  const Duration(milliseconds: 33),
  (timer) async {
    if (routePoints.length < 2) return;

    if (routeIndex >= routePoints.length - 1) {
      movementTimer?.cancel();
      setState(() {
        isMoving = false;
      });
      return;
    }

    animationStep++;

    await updateNavState();

    
    final now = DateTime.now().millisecondsSinceEpoch;
final segmentDuration = 1200.0; // controls speed (lower = faster)

startTime ??= now;

final elapsed = now - startTime!;
final progress = (elapsed / segmentDuration).clamp(0.0, 1.0);
   

    final start = routePoints[routeIndex];
    final end = routePoints[routeIndex + 1];

    final lat = start.latitude + (end.latitude - start.latitude) * progress;
    final lng = start.longitude + (end.longitude - start.longitude) * progress;

    final nextPosition = LatLng(lat, lng);

    final lookAheadIndex = (routeIndex + 3).clamp(0, routePoints.length - 1);
final lookAheadPoint = routePoints[lookAheadIndex];

final targetRotation = calculateBearing(currentPosition, lookAheadPoint);

double angleDiff = targetRotation - carRotation;

while (angleDiff > 180) {
  angleDiff -= 360;
}

while (angleDiff < -180) {
  angleDiff += 360;
}

double rotationSpeed = 0.08;

// boost rotation when turning
if (angleDiff.abs() > 15) {
  rotationSpeed = 0.15;
}

carRotation = carRotation + angleDiff * rotationSpeed;

    setState(() {
      currentPosition = nextPosition;
    });

if (progress >= 1.0) {
  routeIndex++;
  startTime = null;
}



double getDynamicZoom() {
  final distanceText = getDistanceToNextTurn();

  // Turn now → zoom in tight
  if (distanceText.contains("Turn now")) {
    return 19.0;
  }

  // Feet range → medium zoom
  if (distanceText.contains("ft")) {
    return 17.8;
  }

  // Miles → zoom out
  return 17.0;
}


final rotationRadians = carRotation * (math.pi / 180);

double driverOffset = 0.0009;

if (getDistanceToNextTurn().contains("Turn now")) {
  driverOffset = 0.0003;
} else if (getDistanceToNextTurn().contains("ft")) {
  driverOffset = 0.0005;
}

final forwardLook = 0.0004;

final rawCameraTarget = LatLng(
  currentPosition.latitude +
      (driverOffset * math.cos(rotationRadians)) +
      (forwardLook * math.cos(rotationRadians)),
  currentPosition.longitude +
      (driverOffset * math.sin(rotationRadians)) +
      (forwardLook * math.sin(rotationRadians)),
);

final currentCenter = mapController.camera.center;

final smoothing = 0.05;

final cameraTarget = LatLng(
  currentCenter.latitude +
      (rawCameraTarget.latitude - currentCenter.latitude) * smoothing,
  currentCenter.longitude +
      (rawCameraTarget.longitude - currentCenter.longitude) * smoothing,
);

double turnBoost = 0.0;

final turnText = getDistanceToNextTurn();

// Add subtle anticipation
if (turnText.contains("Turn now")) {
  turnBoost = 6.0; // stronger lean
} else if (turnText.contains("ft")) {
  turnBoost = 3.0; // early lean
}

// Apply turn influence BEFORE smoothing
final cameraLeanRotation = carRotation + turnBoost;

// Smooth toward target
smoothRotation =
    smoothRotation + (cameraLeanRotation - smoothRotation) * 0.09;

mapController.moveAndRotate(
  cameraTarget,
  getDynamicZoom(),
  smoothRotation,
);

  });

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
              color: label == "Fuel" && showFuel
    ? Colors.orange.withValues(alpha: 0.35)
    : label == "Food" && showFood
        ? Colors.green.withValues(alpha: 0.35)
        : label == "Lodging" && showLodging
            ? Colors.blue.withValues(alpha: 0.35)
            : Colors.blueAccent.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
          child: Icon(
  icon,
color: label == "Fuel" && showFuel
    ? Colors.orange
    : label == "Lodging" && showLodging
        ? Colors.blue
        : label == "Food" && showFood
            ? Colors.green
            : Colors.white,
  size: 20,
),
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
                urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/navigation-day-v1/tiles/256/{z}/{x}/{y}@2x?access_token=${Config.mapboxToken}',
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
  points: routePoints.take(routeIndex + 1).toList(),
  strokeWidth: 10,
  color: Colors.blue.withValues(alpha: 0.3),
),
Polyline(
  points: routePoints.skip(routeIndex).toList(),
  strokeWidth: 22,
  color: Colors.blueAccent.withValues(alpha: 0.25),
),
Polyline(
  points: routePoints.skip(routeIndex).toList(),
  strokeWidth: 14,
  color: Colors.blueAccent,
),
                ],
              ),
              MarkerLayer(
                markers: [
                  ...fuelMarkers,
                  ...lodgingMarkers,
                  ...foodMarkers,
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
            child: AnimatedContainer(
  duration: const Duration(milliseconds: 450),
  curve: Curves.easeOutCubic,
            
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: getTurnCardColor(),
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
  children: [
    Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: Colors.greenAccent.withValues(alpha: 0.2),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.greenAccent),
      ),
      child: TweenAnimationBuilder<double>(
  tween: Tween(begin: 0, end: getDistanceToNextTurn().contains("Turn now") ? 1.4 : 1.0),
  duration: const Duration(milliseconds: 200),
  curve: Curves.easeInOut,
  builder: (context, scale, child) {
    return Transform.scale(
      scale: scale,
      child: child,
    );
  },
  child: navState != "cruise"
    ? Center(
       child: Transform.rotate(
  angle: carRotation, // already in your code
  child: Icon(
    Icons.navigation,
    size: 32,
    color: Colors.white.withValues(alpha: 0.9),
  ),
),
    )
    : const SizedBox(),
),
    ),

    const SizedBox(width: 16),

    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            getDirectionText(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            getDistanceToNextTurn(),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    ),
  ],
),
            ),
          ),
Positioned(
  top: 110,
  left: 0,
  right: 0,
  child: Center(
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: navState != "cruise"
          ? Transform.rotate(
    angle: carRotation,
    child: Icon(
      Icons.navigation,
      size: 80,
      color: Colors.white.withValues(alpha: 0.9),
    ),
  )
          : const SizedBox(),
    ),
  ),
),
          Positioned(
  top: 100,
  left: 16,
  right: 16,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white24),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Text(
          showFuel ? "Fuel ON" : "Fuel OFF",
          style: TextStyle(
            color: showFuel ? Colors.orange : Colors.white54,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          showFood ? "Food ON" : "Food OFF",
          style: TextStyle(
            color: showFood ? Colors.green : Colors.white54,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          showLodging ? "Lodging ON" : "Lodging OFF",
          style: TextStyle(
            color: showLodging ? Colors.blue : Colors.white54,
            fontWeight: FontWeight.bold,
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
                  quickButton(
  showFuel
    ? Icons.local_gas_station
    : Icons.local_gas_station,
  "Fuel",
 onTap: () {
  if (routePoints.length < 4) {
    print("Route not ready for fuel markers");
    return;
  }

  setState(() {
if (fuelMarkers.isNotEmpty) {
  fuelMarkers = [];
  showFuel = false;
  return;
}

showFuel = true;


fuelMarkers = [];

for (int i = routeIndex + 20; i < routeIndex + 120 && i < routePoints.length; i += 30) {
  fuelMarkers.add(
    Marker(
      point: routePoints[i],
      width: 45,
      height: 45,
      child: GestureDetector(
  onTap: () {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Fuel Stop"),
        content: const Text("Gas station here (demo)"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  },
  child: const Icon(
    Icons.local_gas_station,
    color: Colors.orange,
    size: 35,
  ),
)
    ),
  );
}
  });
},
),
                 quickButton(
  Icons.hotel,
  "Lodging",
  onTap: () {
    setState(() {
      if (lodgingMarkers.isNotEmpty) {
        lodgingMarkers = [];
        showLodging = false;
        return;
      }

      showLodging = true;

      if (routePoints.length < 10) return;

      final interval = (routePoints.length / 5).floor();

      lodgingMarkers = [];

      for (int i = routeIndex + interval; i < routePoints.length; i += interval) {
        lodgingMarkers.add(
          Marker(
            point: routePoints[i],
            width: 45,
            height: 45,
            child: GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text("Lodging"),
                    content: const Text("Hotel here (demo)"),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text("OK"),
                      ),
                    ],
                  ),
                );
              },
              child: const Icon(
                Icons.hotel,
                color: Colors.blue,
                size: 35,
              ),
            ),
          ),
        );
      }
    });
  },
),
                  quickButton(
  Icons.restaurant,
  "Food",
  onTap: () {
    setState(() {
      if (foodMarkers.isNotEmpty) {
        foodMarkers = [];
        showFood = false;
        return;
      }

      showFood = true;

      if (routePoints.length < 10) return;

      final interval = (routePoints.length / 5).floor();

      foodMarkers = [];

      for (int i = routeIndex + interval; i < routePoints.length; i += interval) {
        foodMarkers.add(
          Marker(
            point: routePoints[i],
            width: 45,
            height: 45,
            child: GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text("Food Stop"),
                    content: const Text("Restaurant here (demo)"),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text("OK"),
                      ),
                    ],
                  ),
                );
              },
              child: const Icon(
                Icons.restaurant,
                color: Colors.green,
                size: 35,
              ),
            ),
          ),
        );
      }
    });
  },
),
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