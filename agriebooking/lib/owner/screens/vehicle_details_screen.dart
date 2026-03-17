import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../providers/app_state_provider.dart';
import '../models/request.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'booking_details_screen.dart';
import 'add_vehicle_screen.dart';

class VehicleDetailsScreen extends StatefulWidget {
  final Equipment equipment;

  const VehicleDetailsScreen({super.key, required this.equipment});

  @override
  State<VehicleDetailsScreen> createState() => _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends State<VehicleDetailsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _logController = TextEditingController();
  final List<String> _maintenanceLogs = [
    'Oct 12, 2023: Engine oil changed.',
    'Sep 20, 2023: Tires rotated and pressure checked.',
    'Aug 15, 2023: Routine hydraulics inspection.',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _logController.dispose();
    super.dispose();
  }

  void _addLog() {
    if (_logController.text.isEmpty) return;
    setState(() {
      _maintenanceLogs.insert(0, '${_formatDate(DateTime.now())}: ${_logController.text}');
      _logController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Maintenance log updated')));
  }

  String _formatDate(DateTime date) {
    return '${_getMonth(date.month)} ${date.day}, ${date.year}';
  }

  String _getMonth(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    // Filter bookings for this vehicle
    final allRequests = context.watch<AppStateProvider>().requests;
    final vehicleRequests = allRequests.where((r) => r.equipmentName == widget.equipment.name).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: widget.equipment.image.startsWith('http')
                ? Image.network(widget.equipment.image, fit: BoxFit.cover)
                : Image.file(File(widget.equipment.image), fit: BoxFit.cover),
            ),
            actions: [
              IconButton(
                icon: const Icon(LucideIcons.edit3),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => AddVehicleScreen(equipment: widget.equipment)),
                  );
                },
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.equipment.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(widget.equipment.model, style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: widget.equipment.status == 'available' ? Colors.green[100] : Colors.orange[100],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          widget.equipment.status.toUpperCase(),
                          style: TextStyle(color: widget.equipment.status == 'available' ? Colors.green[800] : Colors.orange[800], fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoItem(LucideIcons.gauge, '${widget.equipment.fuelLevel ?? 0}%', 'Fuel'),
                      _buildInfoItem(LucideIcons.mapPin, '2.5 km', 'Distance'),
                      _buildInfoItem(LucideIcons.wrench, widget.equipment.nextService ?? 'N/A', 'Service'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverAppBarDelegate(
              TabBar(
                controller: _tabController,
                labelColor: const Color(0xFF2F7F33),
                unselectedLabelColor: Colors.grey,
                indicatorColor: const Color(0xFF2F7F33),
                tabs: const [
                  Tab(text: 'Bookings'),
                  Tab(text: 'Maintenance'),
                  Tab(text: 'Availability'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildBookingsTab(vehicleRequests),
            _buildMaintenanceTab(),
            _buildAvailabilityTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF2F7F33), size: 24),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  Widget _buildBookingsTab(List<FarmerRequest> requests) {
    if (requests.isEmpty) {
      return const Center(child: Text('No bookings found for this vehicle'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return Card(
          elevation: 0,
          borderOnForeground: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundImage: NetworkImage(request.farmerAvatar ?? 'https://i.pravatar.cc/150?u=${request.farmerName}'),
              radius: 24,
            ),
            title: Text(request.farmerName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(request.duration),
                const SizedBox(height: 4),
                Text(request.location, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              ],
            ),
            trailing: const Icon(LucideIcons.chevronRight, size: 20),
            onTap: () {
               Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => BookingDetailsScreen(request: request)),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMaintenanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Update Log', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 12),
          TextField(
            controller: _logController,
            decoration: InputDecoration(
              hintText: 'Describe maintenance work...',
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              suffixIcon: IconButton(
                icon: const Icon(LucideIcons.plusCircle, color: Color(0xFF2F7F33)),
                onPressed: _addLog,
              ),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          const Text('History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 12),
          ..._maintenanceLogs.map((log) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.checkCircle2, color: Colors.green, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text(log, style: const TextStyle(fontSize: 14))),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildAvailabilityTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: widget.equipment.status == 'available' ? Colors.green.shade50 : Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: widget.equipment.status == 'available' ? Colors.green.shade200 : Colors.orange.shade200,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current Status', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
                    const SizedBox(height: 4),
                    Text(
                      widget.equipment.status == 'available' ? 'Available for Rent' : 'Currently Unavailable',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: widget.equipment.status == 'available' ? Colors.green.shade800 : Colors.orange.shade800,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: widget.equipment.status == 'available',
                  activeColor: Colors.green,
                  onChanged: (value) async {
                    final newStatus = value ? 'available' : 'unavailable';
                    
                    final updatedVehicle = widget.equipment.copyWith(status: newStatus);
                    
                    // Update globally
                    context.read<AppStateProvider>().updateVehicle(updatedVehicle);
                    
                    // Go back to machinery list so it refreshes cleanly with new state
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Machinery is now $newStatus!')),
                    );
                  },
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Weekly Schedule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              TextButton.icon(
                icon: const Icon(LucideIcons.edit2, size: 14),
                label: const Text('Edit'),
                onPressed: () {},
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF2F7F33)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildScheduleRow('Monday', '08:00 AM - 06:00 PM', true),
          _buildScheduleRow('Tuesday', '08:00 AM - 06:00 PM', true),
          _buildScheduleRow('Wednesday', '08:00 AM - 06:00 PM', true),
          _buildScheduleRow('Thursday', '08:00 AM - 06:00 PM', true),
          _buildScheduleRow('Friday', '08:00 AM - 06:00 PM', true),
          _buildScheduleRow('Saturday', '09:00 AM - 01:00 PM', true),
          _buildScheduleRow('Sunday', 'Closed', false),
          const SizedBox(height: 32),
          const Text('Block Specific Dates', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {},
            icon: const Icon(LucideIcons.calendar),
            label: const Text('Select Dates to Block'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 50),
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleRow(String day, String time, bool isOpen) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(day, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(time, style: TextStyle(color: isOpen ? Colors.black87 : Colors.red)),
        ],
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
