import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finance/providers/route_provider.dart';
import 'package:finance/models/route_plan.dart';

class RouteScreen extends ConsumerStatefulWidget {
  const RouteScreen({super.key});

  @override
  ConsumerState<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends ConsumerState<RouteScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this, initialIndex: DateTime.now().weekday - 1);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _addLocation(int dayOfWeek, List<String> currentLocations, RoutePlan? existingPlan) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add Location for ${_days[dayOfWeek - 1]}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Enter location name'),
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                final newLocation = controller.text.trim();
                final updatedLocations = List<String>.from(currentLocations)..add(newLocation);
                
                final repo = ref.read(routeRepositoryProvider);
                final plan = existingPlan?.copyWith(locations: updatedLocations) ?? 
                    RoutePlan(dayOfWeek: dayOfWeek, locations: updatedLocations);
                    
                await repo.saveRoute(plan);
                ref.invalidate(allRoutesProvider);
                ref.invalidate(todayRouteProvider);
                
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _removeLocation(int dayOfWeek, String locationToRemove, List<String> currentLocations, RoutePlan existingPlan) async {
    final updatedLocations = currentLocations.where((l) => l != locationToRemove).toList();
    final repo = ref.read(routeRepositoryProvider);
    final plan = existingPlan.copyWith(locations: updatedLocations);
    
    await repo.saveRoute(plan);
    ref.invalidate(allRoutesProvider);
    ref.invalidate(todayRouteProvider);
  }

  @override
  Widget build(BuildContext context) {
    final routesAsync = ref.watch(allRoutesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Route Planner'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: _days.map((d) => Tab(text: d)).toList(),
        ),
      ),
      body: routesAsync.when(
        data: (routes) {
          return TabBarView(
            controller: _tabController,
            children: List.generate(7, (index) {
              final dayOfWeek = index + 1;
              final planForDay = routes.cast<RoutePlan?>().firstWhere(
                  (r) => r?.dayOfWeek == dayOfWeek,
                  orElse: () => null);
              final locations = planForDay?.locations ?? [];

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: locations.length + 1,
                itemBuilder: (context, i) {
                  if (i == locations.length) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: ElevatedButton.icon(
                        onPressed: () => _addLocation(dayOfWeek, locations, planForDay),
                        icon: const Icon(Icons.add_location_alt),
                        label: const Text('Add Location'),
                      ),
                    );
                  }

                  final location = locations[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.location_on, size: 20),
                      ),
                      title: Text(location),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _removeLocation(dayOfWeek, location, locations, planForDay!),
                      ),
                    ),
                  );
                },
              );
            }),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
