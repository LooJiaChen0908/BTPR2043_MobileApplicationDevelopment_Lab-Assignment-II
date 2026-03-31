import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  final String title;
  const HomeScreen({super.key, required this.title});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapController = MapController();

  final double _radius = 200.0;
  final List<Map<String, dynamic>> _fairs = [
    {"name": "Southern Education Fair", "lat": 1.5336, "lng": 103.6819, "points": 10},
    {"name": "UTM Campus Career Day", "lat": 1.5799, "lng": 103.6008, "points": 30},
    {"name": "JB Career Expo", "lat": 1.4927, "lng": 103.7414, "points": 15},
    {"name": "Skudai Job Fair", "lat": 1.5461, "lng": 103.6420, "points": 20},
    {"name": "Eco Palladium Career Hub", "lat": 1.5794, "lng": 103.7381, "points": 25},
    {"name": "Paradigm Mall Education Fair", "lat": 1.5144, "lng": 103.6672, "points": 12},
  ];

  LatLng? _currentP;
  String _address = "Fetching address...";
  bool _isAtFair = false;
  int _totalPoints = 0;

  Map<String, dynamic>? _selectedFair;
  String _selectedFairAddress = "";
  double _distanceToSelected = 0.0;

  Map<String, dynamic>? _nearestFair;
  double _distanceToNearest = 0.0;

  @override
  void initState() {
    super.initState();
    _loadPoints();
    _getLocation();
  }

  Future<void> _loadPoints() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _totalPoints = prefs.getInt('total_points') ?? 0;
    });
  }

  Future<void> _getLocation() async {
    Position position = await Geolocator.getCurrentPosition();
    LatLng userP = LatLng(position.latitude, position.longitude);

    Map<String, dynamic>? closestFair;
    double minDistance = double.infinity;

    for (var fair in _fairs) {
      double distance = Geolocator.distanceBetween(
          position.latitude, position.longitude, fair['lat'], fair['lng']);
      if (distance < minDistance) {
        minDistance = distance;
        closestFair = fair;
      }
    }

    String addr = "Address unavailable";
    try {
      List<Placemark> p = await placemarkFromCoordinates(userP.latitude, userP.longitude);
      if (p.isNotEmpty) addr = "${p.first.street}, ${p.first.locality}";
    } catch (e) {
      addr = "Lat: ${userP.latitude}, Lon: ${userP.longitude}";
    }

    setState(() {
      _currentP = userP;
      _nearestFair = closestFair;
      _distanceToNearest = minDistance;
      _address = addr;
      _isAtFair = minDistance <= _radius;
    });
  }

  Future<void> _selectFair(Map<String, dynamic> fair) async {
    Position position = await Geolocator.getCurrentPosition();
    double distance = Geolocator.distanceBetween(
        position.latitude, position.longitude, fair['lat'], fair['lng']);

    String fairAddr = "Fetching...";
    try {
      List<Placemark> p = await placemarkFromCoordinates(fair['lat'], fair['lng']);
      if (p.isNotEmpty) fairAddr = "${p.first.street}, ${p.first.locality}";
    } catch (e) {
      fairAddr = "Lat: ${fair['lat']}, Lon: ${fair['lng']}";
    }

    setState(() {
      _selectedFair = fair;
      _distanceToSelected = distance;
      _selectedFairAddress = fairAddr;
      _mapController.move(LatLng(fair['lat'], fair['lng']), 17.0);
    });
  }

  Future<void> _joinFair() async {
    // Check if user is at the SELECTED fair
    if (_selectedFair != null && _distanceToSelected <= _radius) {
      final prefs = await SharedPreferences.getInstance();
      
      _totalPoints += (_selectedFair!['points'] as int); // Use points from selection
      await prefs.setInt('total_points', _totalPoints);
      
      String timestamp = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
      List<String> history = prefs.getStringList('participation_history') ?? [];
      history.add("${_selectedFair!['name']}|${_selectedFair!['points']}|$timestamp");
      await prefs.setStringList('participation_history', history);
      
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Successfully joined the fair!"))
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: _currentP == null 
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(initialCenter: _currentP!, initialZoom: 13),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.btpr2043_labassignment2', 
                    ),
                    if (_nearestFair != null)
                      CircleLayer(circles: [
                        CircleMarker(
                          point: LatLng(_nearestFair!['lat'], _nearestFair!['lng']),
                          color: Colors.blue.withOpacity(0.3),
                          useRadiusInMeter: true,
                          radius: _radius,
                        ),
                      ]),
                    MarkerLayer(markers: [
                      if (_currentP != null)
                        Marker(point: _currentP!, child: const Icon(Icons.person_pin_circle, color: Colors.blue, size: 40)),
                      ..._fairs.map((fair) => Marker(
                        point: LatLng(fair['lat'], fair['lng']),
                        child: GestureDetector(
                          onTap: () => _selectFair(fair), // Using selectFair instead of zoomToFair
                          child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                        ),
                      )),
                    ]),
                  ],
                ),
          ),
          Expanded(
            flex: 1,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Task 1: UI Selection
                  SizedBox(
                    height: 50,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _fairs.map((fair) => Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ActionChip(
                          label: Text(fair['name']),
                          onPressed: () => _selectFair(fair),
                        ),
                      )).toList(),
                    ),
                  ),
                  const Divider(),
                  if (_selectedFair != null) ...[
                    Text("Selected Fair: ${_selectedFair!['name']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text("Location: $_selectedFairAddress"),
                    Text("Points: ${_selectedFair!['points']}"),
                    Text("Distance from you: ${(_distanceToSelected / 1000).toStringAsFixed(2)} km"),
                    Text(
                      _distanceToSelected <= _radius ? "Status: At Fair" : "Status: Not At Fair",
                      style: TextStyle(
                        color: _distanceToSelected <= _radius ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold
                      ),
                    ),
                  ],
                  const Divider(),
                  Text("Total Points Earned: $_totalPoints", style: const TextStyle(fontSize: 18)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (_selectedFair != null && _distanceToSelected <= _radius) ? _joinFair : null,
                      child: const Text("Join Fair"),
                    ),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const HistoryScreen()),
                        );
                      },
                      child: const Text("View Participation History"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}