import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/optimized_event_provider.dart';
import '../models/event_model.dart';
import 'event_detail_screen.dart';

// TODO: For Google Maps integration, add:
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// and replace the custom InteractiveViewer with GoogleMap widget

class InteractiveMapScreen extends StatefulWidget {
  const InteractiveMapScreen({super.key});

  @override
  State<InteractiveMapScreen> createState() => _InteractiveMapScreenState();
}

class _InteractiveMapScreenState extends State<InteractiveMapScreen> {
  final TransformationController _transformationController =
      TransformationController();
  Event? _selectedEvent;
  bool _showTodayEvents = true;
  bool _showBuildings = true;

  // Predefined positions for different locations on campus
  final Map<String, Offset> _locationPositions = {
    'The Quad': const Offset(0.5, 0.35),
    'Student Center Cafeteria': const Offset(0.3, 0.6),
    'Recreation Hall': const Offset(0.4, 0.4),
    'Main Entrance': const Offset(0.2, 0.8),
    'International Student Center': const Offset(0.7, 0.3),
    'Commuter Lounge': const Offset(0.8, 0.7),
    'Residence Hall Common Room': const Offset(0.6, 0.8),
    'Main Office': const Offset(0.4, 0.2),
    'Campus Field': const Offset(0.1, 0.4),
    'Tech Lab': const Offset(0.75, 0.5),
    'Library': const Offset(0.55, 0.25),
    'Gymnasium': const Offset(0.15, 0.7),
  };

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  Offset _getEventPosition(Event event) {
    return _locationPositions[event.location] ?? const Offset(0.5, 0.5);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF667eea),
              Color(0xFF764ba2),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    // Title centered
                    const Text(
                      'Campus Map',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Toggle buttons row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _showTodayEvents = !_showTodayEvents;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: _showTodayEvents
                                  ? Colors.pink
                                  : Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(25),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _showTodayEvents
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'Today\'s Events',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _showBuildings = !_showBuildings;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: _showBuildings
                                  ? Colors.pink
                                  : Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(25),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _showBuildings
                                      ? Icons.location_city
                                      : Icons.location_city_outlined,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'Buildings',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Interactive Map
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: InteractiveViewer(
                      transformationController: _transformationController,
                      minScale: 0.5,
                      maxScale: 3.0,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFE8F5E8), // Light green
                              Color(0xFFFFF8DC), // Light yellow
                              Color(0xFFE6E6FA), // Light purple
                            ],
                            stops: [0.0, 0.5, 1.0],
                          ),
                        ),
                        child: Stack(
                          children: [
                            // Campus roads and paths (always visible)
                            ..._buildCampusRoads(),

                            // Campus buildings (conditional)
                            if (_showBuildings) ..._buildCampusBuildings(),

                            // Event markers (conditional and filtered)
                            Consumer<OptimizedEventProvider>(
                              builder: (context, eventProvider, child) {
                                final now = DateTime.now();
                                final today =
                                    DateTime(now.year, now.month, now.day);

                                // Filter events based on toggle state
                                final eventsToShow = _showTodayEvents
                                    ? eventProvider.events.where((event) {
                                        final eventDate = DateTime(
                                            event.dateTime.year,
                                            event.dateTime.month,
                                            event.dateTime.day);
                                        return eventDate
                                            .isAtSameMomentAs(today);
                                      }).toList()
                                    : eventProvider.events;

                                return Stack(
                                  children: eventsToShow.map((event) {
                                    final position = _getEventPosition(event);
                                    return _buildEventMarker(event, position);
                                  }).toList(),
                                );
                              },
                            ),

                            // Selected event info
                            if (_selectedEvent != null)
                              _buildSelectedEventInfo(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Legend
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildLegendItem(Icons.location_on, Colors.red, 'Academic'),
                    _buildLegendItem(Icons.celebration, Colors.blue, 'Social'),
                    _buildLegendItem(Icons.sports, Colors.green, 'Sports'),
                    _buildLegendItem(Icons.palette, Colors.purple, 'Cultural'),
                    _buildLegendItem(Icons.build, Colors.orange, 'Workshop'),
                  ],
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCampusRoads() {
    return [
      // Main road - Devonshire Place
      Positioned(
        left: 0,
        bottom: MediaQuery.of(context).size.height * 0.3,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.4,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.grey[400],
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),

      // Vertical road
      Positioned(
        left: MediaQuery.of(context).size.width * 0.25,
        top: 0,
        child: Container(
          width: 6,
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: BoxDecoration(
            color: Colors.grey[400],
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),

      // Campus pathways
      Positioned(
        left: MediaQuery.of(context).size.width * 0.4,
        top: MediaQuery.of(context).size.height * 0.3,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.3,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.brown[300],
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildCampusBuildings() {
    return [
      // University of Toronto main building
      Positioned(
        left: MediaQuery.of(context).size.width * 0.35,
        top: MediaQuery.of(context).size.height * 0.2,
        child: Container(
          width: 100,
          height: 60,
          decoration: BoxDecoration(
            color: Colors.brown.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.brown.withOpacity(0.5)),
          ),
          child: const Center(
            child: Text(
              'University of\nToronto',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.brown,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),

      // Varsity Centre
      Positioned(
        left: MediaQuery.of(context).size.width * 0.1,
        top: MediaQuery.of(context).size.height * 0.05,
        child: Container(
          width: 80,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.withOpacity(0.5)),
          ),
          child: const Center(
            child: Text(
              'Varsity Centre',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),

      // Gerald Larkin Building
      Positioned(
        left: MediaQuery.of(context).size.width * 0.15,
        top: MediaQuery.of(context).size.height * 0.45,
        child: Container(
          width: 90,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.withOpacity(0.5)),
          ),
          child: const Center(
            child: Text(
              'Gerald Larkin\nBuilding',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.orange,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),

      // Munk Centre
      Positioned(
        left: MediaQuery.of(context).size.width * 0.6,
        top: MediaQuery.of(context).size.height * 0.6,
        child: Container(
          width: 80,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.teal.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.teal.withOpacity(0.5)),
          ),
          child: const Center(
            child: Text(
              'Munk Centre',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.teal,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildEventMarker(Event event, Offset position) {
    final screenSize = MediaQuery.of(context).size;
    final isSelected = _selectedEvent?.id == event.id;

    return Positioned(
      left: screenSize.width * position.dx - 25,
      top: screenSize.height * position.dy - 25,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedEvent = isSelected ? null : event;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: isSelected ? 60 : 50,
          height: isSelected ? 60 : 50,
          decoration: BoxDecoration(
            color: event.color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: event.color.withOpacity(0.4),
                blurRadius: isSelected ? 20 : 15,
                spreadRadius: isSelected ? 8 : 5,
              ),
            ],
            border: Border.all(
              color: Colors.white,
              width: isSelected ? 4 : 3,
            ),
          ),
          child: Icon(
            event.icon,
            color: Colors.white,
            size: isSelected ? 28 : 24,
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedEventInfo() {
    return Positioned(
      top: 20,
      left: 20,
      right: 20,
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EventDetailScreen(event: _selectedEvent!),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _selectedEvent!.color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _selectedEvent!.icon,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedEvent!.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          _selectedEvent!.location,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedEvent = null;
                      });
                    },
                    child: const Icon(
                      Icons.close,
                      color: Colors.grey,
                      size: 24,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Tap for details',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(IconData icon, Color color, String label) {
    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }
}
