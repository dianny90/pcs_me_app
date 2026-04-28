import 'package:flutter/material.dart';
import 'map_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
class StopModel {
  final String dayTitle;
  final String routeText;
  final String hotel;
  final String food;
  final String note;

  StopModel({
    required this.dayTitle,
    required this.routeText,
    required this.hotel,
    required this.food,
    required this.note,
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: "env.txt");

  runApp(const PCSMeApp());
}

class PCSMeApp extends StatelessWidget {
  const PCSMeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PCS Me',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1020),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF11182D),
          elevation: 0,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Widget buildCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151D35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.blue.withValues(alpha: 0.18),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.white54),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PCS Me'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            const SizedBox(height: 10),
            const Text(
              'Plan your PCS smarter',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Trips, family needs, pets, route stops, and military-friendly places all in one app.',
              style: TextStyle(
                fontSize: 15,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 28),
            GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TripBuilderScreen(),
      ),
    );
  },
  child: buildCard(
    icon: Icons.map,
    title: 'Build My Trip',
    subtitle: 'Create a road trip plan from one base to another.',
  ),
),
            buildCard(
              icon: Icons.family_restroom,
              title: 'Family Travel Setup',
              subtitle: 'Choose spouse, kids, pets, and number of vehicles.',
            ),
            buildCard(
              icon: Icons.hotel,
              title: 'Military-Friendly Stays',
              subtitle: 'Find stops and lodging that work for military families.',
            ),
            buildCard(
              icon: Icons.rate_review,
              title: 'PCS Reviews',
              subtitle: 'See tips and reviews from other traveling families.',
            ),
          ],
        ),
      ),
    );
  }
}
class TripBuilderScreen extends StatefulWidget {
  const TripBuilderScreen({super.key});

  @override
  State<TripBuilderScreen> createState() => _TripBuilderScreenState();
}

class _TripBuilderScreenState extends State<TripBuilderScreen> {
  String fromBase = '';
  String toBase = '';
  String travelType = 'Solo';
  int vehicles = 1;

  final travelOptions = ['Solo', 'Spouse', 'Family', 'Family + Pets'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Build Your PCS Trip'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            const Text(
              'Start Planning',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            TextField(
              decoration: const InputDecoration(
                labelText: 'From Base',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => fromBase = value,
            ),

            const SizedBox(height: 16),

            TextField(
              decoration: const InputDecoration(
                labelText: 'To Base',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => toBase = value,
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField(
              value: travelType,
              items: travelOptions.map((option) {
                return DropdownMenuItem(
                  value: option,
                  child: Text(option),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  travelType = value.toString();
                });
              },
              decoration: const InputDecoration(
                labelText: 'Travel Type',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Number of Vehicles',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                vehicles = int.tryParse(value) ?? 1;
              },
            ),

            const SizedBox(height: 24),

           ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TripSummaryScreen(
          fromBase: fromBase,
          toBase: toBase,
          travelType: travelType,
          vehicles: vehicles,
        ),
      ),
    );
  },
  child: const Text('Generate Trip'),
),
          ],
        ),
      ),
    );
  }
}
class TripSummaryScreen extends StatelessWidget {
  final String fromBase;
  final String toBase;
  final String travelType;
  final int vehicles;

  const TripSummaryScreen({
    super.key,
    required this.fromBase,
    required this.toBase,
    required this.travelType,
    required this.vehicles,
  });
List<StopModel> buildStopModels(String from, String to, String travelType) {
  final stopStrings = generateStops(from, to, travelType);

  return stopStrings.map((stop) {
    final parts = stop.split(': ');
    final dayTitle = parts[0];
    final routeText = parts.length > 1 ? parts[1] : stop;
    final suggestion = getStopSuggestion(routeText, travelType);

    return StopModel(
      dayTitle: dayTitle,
      routeText: routeText,
      hotel: suggestion['hotel'] ?? '',
      food: suggestion['food'] ?? '',
      note: suggestion['note'] ?? '',
    );
  }).toList();
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Summary'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          
          children: [
            const Text(
              'Your PCS Plan',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

           Text('From: $fromBase'),
const SizedBox(height: 10),

Text('To: $toBase'),
const SizedBox(height: 10),

Text('Travel Type: $travelType'),
const SizedBox(height: 10),

Text('Vehicles: $vehicles'),

const SizedBox(height: 20),

Text(
  'Estimated Distance: ${estimateDistance(fromBase, toBase)} miles',
  style: const TextStyle(fontWeight: FontWeight.bold),
),

const SizedBox(height: 10),

Text(
  'Suggested Travel Days: ${estimateDays(fromBase, toBase)} days',
  style: const TextStyle(fontWeight: FontWeight.bold),
),
const SizedBox(height: 16),

ElevatedButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MapScreen(),
      ),
    );
  },
  icon: const Icon(Icons.map),
  label: const Text('Open Route Map'),
),
const SizedBox(height: 20),

const Text(
  'Suggested Stops',
  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
),

const SizedBox(height: 10),

...buildStopModels(fromBase, toBase, travelType).map((stop) {
  final dayTitle = stop.dayTitle;
  final routeText = stop.routeText;
  final hotel = stop.hotel;
  final food = stop.food;
  final note = stop.note;

  return ExpandableStopCard(
  dayTitle: dayTitle,
  routeText: routeText,
  hotel: hotel,
  food: food,
  note: note,
);
}),
          ],
        ),
      ),
    );
  }
  int estimateDistance(String from, String to) {
  if (from.toLowerCase().contains('liberty') &&
      to.toLowerCase().contains('jblm')) {
    return 2800;
  }
  return 1200;
}

int estimateDays(String from, String to) {
  int distance = estimateDistance(from, to);
  return (distance / 500).ceil();
}
}
int estimateDistance(String from, String to) {
  if (from.toLowerCase().contains('liberty') &&
      to.toLowerCase().contains('jblm')) {
    return 2800;
  }
  return 1200;
}
Color getBadgeColor(String badge) {
  switch (badge) {
    case 'Pet Friendly':
      return Colors.green;
    case 'Military Hotel':
      return Colors.blue;
    case 'Family Friendly':
      return Colors.purple;
    default:
      return Colors.grey;
  }
}
List<String> getBadges(String hotel, String food, String note) {
  final badges = <String>[];

  final hotelText = hotel.toLowerCase();
  final foodText = food.toLowerCase();
  final noteText = note.toLowerCase();

  if (hotelText.contains('pet') || foodText.contains('dog') || noteText.contains('pet')) {
    badges.add('Pet Friendly');
  }

  if (hotelText.contains('family') || noteText.contains('kids') || noteText.contains('family')) {
    badges.add('Family Friendly');
  }

  if (hotelText.contains('marriott') ||
      hotelText.contains('hyatt') ||
      hotelText.contains('holiday inn') ||
      hotelText.contains('drury')) {
    badges.add('Military Hotel');
  }

  if (badges.isEmpty) {
    badges.add('PCS Stop');
  }

  return badges;
}

int estimateDays(String from, String to) {
  int distance = estimateDistance(from, to);
  return (distance / 500).ceil();
}

List<String> generateStops(String from, String to, String travelType) {
  if (from.toLowerCase().contains('liberty') &&
      to.toLowerCase().contains('jblm')) {

    if (travelType == 'Solo') {
      return [
        'Day 1: Fayetteville → Nashville',
        'Day 2: Nashville → Kansas City',
        'Day 3: Kansas City → Denver',
        'Day 4: Denver → Boise',
        'Day 5: Boise → JBLM',
      ];
    }

    if (travelType == 'Family') {
      return [
        'Day 1: Fayetteville → Nashville',
        'Day 2: Nashville → St. Louis',
        'Day 3: St. Louis → Kansas City',
        'Day 4: Kansas City → Denver',
        'Day 5: Denver → Boise',
        'Day 6: Boise → JBLM',
      ];
    }

    if (travelType == 'Family + Pets') {
      return [
        'Day 1: Fayetteville → Asheville',
        'Day 2: Asheville → Louisville',
        'Day 3: Louisville → St. Louis',
        'Day 4: St. Louis → Kansas City',
        'Day 5: Kansas City → Denver',
        'Day 6: Denver → Salt Lake City',
        'Day 7: Salt Lake City → Boise',
        'Day 8: Boise → JBLM',
      ];
    }
  }

  return [
    'Day 1: Start driving',
    'Day 2: Continue trip',
    'Day 3: Arrive destination',
  ];
  
}
Map<String, String> getStopSuggestion(String routeText, String travelType) {
  if (routeText.contains('Asheville')) {
  if (travelType.contains('Pets')) {
    return {
      'hotel': 'Pet-friendly Marriott in Asheville',
      'food': 'Dog-friendly outdoor dining nearby',
      'note': 'Great stop with pet walking areas',
    };
  } else if (travelType.contains('Family')) {
    return {
      'hotel': 'Family suites Marriott Asheville',
      'food': 'Chick-fil-A and Culver’s nearby',
      'note': 'Good mountain stop for kids and rest',
    };
  } else {
    return {
      'hotel': 'Budget hotel near highway',
      'food': 'Quick fast food options',
      'note': 'Efficient solo travel stop',
    };
  }
}


  if (routeText.contains('Louisville')) {
    return {
      'hotel': 'Hyatt Place Louisville East',
      'food': 'Texas Roadhouse and Panera nearby',
      'note': 'Easy overnight stop with plenty of food and gas options',
    };
  }

  if (routeText.contains('St. Louis')) {
    return {
      'hotel': 'Drury Inn with family-friendly rooms',
      'food': 'Raising Cane’s and Starbucks nearby',
      'note': 'Strong mid-route stop with many hotel choices',
    };
  }

  if (routeText.contains('Kansas City')) {
    return {
      'hotel': 'Embassy Suites Kansas City',
      'food': 'Freddy’s and Chipotle nearby',
      'note': 'Good place to rest before the western leg of the trip',
    };
  }

  if (routeText.contains('Denver')) {
    return {
      'hotel': 'La Quinta with pet-friendly availability',
      'food': 'IHOP and Chick-fil-A nearby',
      'note': 'Popular PCS stop before mountain driving',
    };
  }

  if (routeText.contains('Boise')) {
    return {
      'hotel': 'Holiday Inn Boise',
      'food': 'Five Guys and Panda Express nearby',
      'note': 'Comfortable final overnight stop before JBLM',
    };
  }

  return {
    'hotel': 'Standard family-friendly hotel',
    'food': 'Fast food and sit-down options nearby',
    'note': 'Solid stop for fuel, food, and overnight rest',
  };
}
class StopDetailsScreen extends StatelessWidget {
  final String dayTitle;
  final String routeText;
  final String hotel;
  final String food;
  final String note;

  const StopDetailsScreen({
    super.key,
    required this.dayTitle,
    required this.routeText,
    required this.hotel,
    required this.food,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(dayTitle),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            Text(
              routeText,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.hotel, size: 22, color: Colors.white70),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hotel,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.restaurant, size: 22, color: Colors.white70),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    food,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 22, color: Colors.white70),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    note,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
class StopCard extends StatelessWidget {
  final String dayTitle;
  final String routeText;
  final String hotel;
  final String food;
  final String note;
  final List<String> badges;
  final VoidCallback onTap;

  const StopCard({
    super.key,
    required this.dayTitle,
    required this.routeText,
    required this.hotel,
    required this.food,
    required this.note,
    required this.badges,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF151D35),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dayTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
  routeText,
  style: const TextStyle(
    color: Colors.white70,
    fontSize: 15,
  ),
),
const SizedBox(height: 10),

Wrap(
  spacing: 8,
  runSpacing: 8,
  children: badges.map((badge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
  color: getBadgeColor(badge).withOpacity(0.15),
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: getBadgeColor(badge)),
  boxShadow: [
    BoxShadow(
      color: getBadgeColor(badge).withOpacity(0.4),
      blurRadius: 8,
      spreadRadius: 1,
    ),
  ],
),
      child: Text(
        badge,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }).toList(),
),

const SizedBox(height: 12),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.hotel, size: 18, color: Colors.white70),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Hotel: $hotel',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.restaurant, size: 18, color: Colors.white70),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Food: $food',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 18, color: Colors.white70),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Note: $note',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
class ExpandableStopCard extends StatefulWidget {
  final String dayTitle;
  final String routeText;
  final String hotel;
  final String food;
  final String note;

  const ExpandableStopCard({
    super.key,
    required this.dayTitle,
    required this.routeText,
    required this.hotel,
    required this.food,
    required this.note,
  });

  @override
  State<ExpandableStopCard> createState() => _ExpandableStopCardState();
}

class _ExpandableStopCardState extends State<ExpandableStopCard> {
  bool isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() {
          isExpanded = !isExpanded;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF151D35),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.dayTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.routeText,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: getBadges(widget.hotel, widget.food, widget.note)
                  .map((badge) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: getBadgeColor(badge).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: getBadgeColor(badge)),
                    boxShadow: [
                      BoxShadow(
                        color: getBadgeColor(badge).withOpacity(0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.hotel, size: 18, color: Colors.white70),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Hotel: ${widget.hotel}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.restaurant, size: 18, color: Colors.white70),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Food: ${widget.food}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 18, color: Colors.white70),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Note: ${widget.note}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),

            if (isExpanded) ...[
              const SizedBox(height: 12),
              const Divider(color: Colors.white24),
              const SizedBox(height: 8),
              const Text(
                'Extra Details',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Fuel stops, rest areas, and more stop details coming soon.',
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 10),

ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StopDetailsScreen(
          dayTitle: widget.dayTitle,
          routeText: widget.routeText,
          hotel: widget.hotel,
          food: widget.food,
          note: widget.note,
        ),
      ),
    );
  },
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.blueAccent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    ),
  ),
  child: const Text("View Full Details"),
),
            ],
          ],
        ),
      ),
    );
  }
}