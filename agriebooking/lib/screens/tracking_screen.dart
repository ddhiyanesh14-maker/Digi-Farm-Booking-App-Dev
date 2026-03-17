import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import 'package:geolocator/geolocator.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  double _tractorTop = 200;
  double _tractorLeft = 150;
  late final RealtimeChannel _channel;

  /// Periodically fetch the device's real location to update on the map as the "Tracker"
  void _startLiveTracking() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;
    
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission != LocationPermission.always && permission != LocationPermission.whileInUse) return;
    }

    // Continuously stream location updates natively
    Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 10,
        )
    ).listen((Position position) {
      if (!mounted) return;
      setState(() {
         // UI demonstration: Convert lat/lng to visual top/left boundaries
         _tractorTop = 150 + ((position.latitude.abs() % 1) * 100);
         _tractorLeft = 100 + ((position.longitude.abs() % 1) * 100);
      });
      
      // Opt-in Realtime Supabase Broadcast
      // If we are broadcasting as a driver:
      /* 
       Supabase.instance.client.from('tracking').insert({
         'booking_id': '...',
         'latitude': position.latitude,
         'longitude': position.longitude,
       }); 
      */
    });
  }

  @override
  void initState() {
    super.initState();
    // Subscribes to the live table AND starts tracking local changes if we are the driver
    _channel = Supabase.instance.client
        .channel('public:tracking')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'tracking',
          callback: (payload) {
            final newRecord = payload.newRecord;
            setState(() {
              final lat = (newRecord['latitude'] as num? ?? 0).toDouble();
              final lng = (newRecord['longitude'] as num? ?? 0).toDouble();
              // UI demonstration: Convert lat/lng to visual top/left boundaries
              _tractorTop = 150 + (lat % 1) * 200;
              _tractorLeft = 100 + (lng % 1) * 200;
            });
          },
        )
        .subscribe();
        
    final state = context.read<AppState>();
    if (state.selectedBooking != null) {
      state.startTrackingSimulation(state.selectedBooking!.id);
    }
    _startLiveTracking();
  }

  @override
  void dispose() {
    Supabase.instance.client.removeChannel(_channel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Track My Booking', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => state.setScreen('bookings'),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                // Mock Map View
                Container(
                  color: isDark ? const Color(0xFF1E293B) : AppTheme.slate50,
                  width: double.infinity,
                  height: double.infinity,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.map, size: 64, color: AppTheme.slate300),
                        const SizedBox(height: 16),
                        Text(
                          'Real-time GPS Map View',
                          style: TextStyle(color: AppTheme.slate400, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
                // Mock Driver/Equipment Marker
                AnimatedPositioned(
                  duration: const Duration(seconds: 1),
                  top: _tractorTop,
                  left: _tractorLeft,
                  child: const Icon(Icons.agriculture, size: 40, color: AppTheme.green700),
                ),
                // Mock Destination Marker
                const Positioned(
                  bottom: 200,
                  right: 100,
                  child: Icon(LucideIcons.mapPin, size: 40, color: Colors.red),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, -10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.network('https://picsum.photos/seed/truck/100/100', width: 48, height: 48, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Arriving in 15 mins', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Theme.of(context).textTheme.bodyLarge?.color)),
                            const Text('John Deere 5050D', style: TextStyle(fontSize: 14, color: AppTheme.slate500)),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        _buildActionButton(
                          context, 
                          LucideIcons.phone, 
                          AppTheme.green700,
                          () => state.launchPhone('+919876543210'),
                        ),
                        const SizedBox(width: 12),
                        _buildActionButton(
                          context, 
                          LucideIcons.messageCircle, 
                          Colors.blue,
                          () => state.launchSms('+919876543210'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildStatusItem(context, 'Order Confirmed', '10:30 AM', true),
                _buildStatusItem(context, 'Heading to your farm', '10:45 AM (Current)', true, isCurrent: true),
                _buildStatusItem(context, 'Expected Arrival', '11:00 AM', false),
                const SizedBox(height: 24),
                Row(
                  children: [
                    _buildStatCard(context, 'Distance', '3.2 km', LucideIcons.map),
                    const SizedBox(width: 16),
                    _buildStatCard(context, 'Arrival', '15 min', LucideIcons.clock),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showExtensionDialog(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AppTheme.green700),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Extend Booking', style: TextStyle(color: AppTheme.green700, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => state.setScreen('vehicle-status'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.green700,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Confirm Receipt', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showExtensionDialog(BuildContext context) {
    final state = context.read<AppState>();
    int selectedHours = 1;
    int selectedMinutes = 0;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Extend Booking', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('How long would you like to extend your booking?'),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildPicker(
                    'Hours', 
                    selectedHours, 
                    (val) => setDialogState(() => selectedHours = val),
                    12
                  ),
                  const SizedBox(width: 24),
                  _buildPicker(
                    'Minutes', 
                    selectedMinutes, 
                    (val) => setDialogState(() => selectedMinutes = val),
                    59,
                    step: 15
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.slate400)),
            ),
            ElevatedButton(
              onPressed: () {
                state.extendBooking(selectedHours, selectedMinutes);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Booking Extended by $selectedHours hrs $selectedMinutes mins'),
                    backgroundColor: AppTheme.green700,
                  )
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.green700,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPicker(String label, int current, Function(int) onUpdate, int max, {int step = 1}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.slate500)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.slate100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove, size: 16),
                onPressed: () {
                  if (current >= step) onUpdate(current - step);
                },
              ),
              Text(
                current.toString().padLeft(2, '0'), 
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
              ),
              IconButton(
                icon: const Icon(Icons.add, size: 16),
                onPressed: () {
                  if (current + step <= max) onUpdate(current + step);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(BuildContext context, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.slate100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.green700, size: 20),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.slate400)),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusItem(BuildContext context, String title, String time, bool isDone, {bool isCurrent = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: isCurrent ? AppTheme.green700 : (isDone ? AppTheme.green700 : AppTheme.slate300),
                  shape: BoxShape.circle,
                ),
              ),
              if (title != 'Expected Arrival')
                Container(
                  width: 2,
                  height: 30,
                  color: isDone ? AppTheme.green700 : AppTheme.slate200,
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title, 
                  style: TextStyle(
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                    color: isCurrent ? AppTheme.green700 : (isDone ? Theme.of(context).textTheme.bodyLarge?.color : AppTheme.slate400),
                  ),
                ),
                Text(time, style: const TextStyle(fontSize: 12, color: AppTheme.slate400)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
