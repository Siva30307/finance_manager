import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/route_plan.dart';

class RouteRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionPath = 'routes';

  Future<List<RoutePlan>> getAllRoutes() async {
    final snapshot = await _firestore.collection(_collectionPath).get();
    return snapshot.docs.map((doc) => RoutePlan.fromMap(doc.data(), id: doc.id)).toList();
  }

  Future<RoutePlan?> getRouteForDay(int dayOfWeek) async {
    final snapshot = await _firestore
        .collection(_collectionPath)
        .where('dayOfWeek', isEqualTo: dayOfWeek)
        .limit(1)
        .get();
        
    if (snapshot.docs.isNotEmpty) {
      return RoutePlan.fromMap(snapshot.docs.first.data(), id: snapshot.docs.first.id);
    }
    return null;
  }

  Future<void> saveRoute(RoutePlan route) async {
    if (route.id != null) {
      // Update existing
      await _firestore.collection(_collectionPath).doc(route.id).update(route.toMap());
    } else {
      // Check if a route for this day already exists to avoid duplicates
      final existing = await getRouteForDay(route.dayOfWeek);
      if (existing != null) {
        await _firestore.collection(_collectionPath).doc(existing.id).update(route.toMap());
      } else {
        await _firestore.collection(_collectionPath).add(route.toMap());
      }
    }
  }
}
