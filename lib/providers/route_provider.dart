import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repository/route_repository.dart';
import '../models/route_plan.dart';

final routeRepositoryProvider = Provider<RouteRepository>((ref) {
  return RouteRepository();
});

final allRoutesProvider = FutureProvider<List<RoutePlan>>((ref) async {
  final repo = ref.watch(routeRepositoryProvider);
  return repo.getAllRoutes();
});

final todayRouteProvider = FutureProvider<RoutePlan?>((ref) async {
  final repo = ref.watch(routeRepositoryProvider);
  final today = DateTime.now().weekday; // 1 = Monday, 7 = Sunday
  return repo.getRouteForDay(today);
});
