import 'package:flutter_dotenv/flutter_dotenv.dart';

class Config {
  static String get mapboxToken => dotenv.env['MAPBOX_TOKEN'] ?? '';
}