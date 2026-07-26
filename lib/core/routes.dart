import 'package:flutter/material.dart';
import '../screens/login/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/customers/add_customer_screen.dart';
import '../screens/customers/customer_detail_screen.dart';
import '../screens/collections/collection_screen.dart';
import '../screens/routes/route_screen.dart';

/// Centralised route definitions and route-generation logic.
///
/// All named routes are defined as static constants. The
/// [generateRoute] method maps route names to their corresponding
/// screen widgets, passing arguments where required.
class AppRoutes {
  // Prevent instantiation.
  AppRoutes._();

  /// Login / authentication screen.
  static const String login = '/login';

  /// Main home screen with bottom navigation.
  static const String home = '/home';

  /// Screen to add a new customer.
  static const String addCustomer = '/add-customer';

  /// Screen to edit an existing customer (expects a [Customer] argument).
  static const String editCustomer = '/edit-customer';

  /// Customer detail / history screen (expects a [String] customer ID).
  static const String customerDetail = '/customer-detail';

  /// Screen to record a new collection (optionally pre-selects a customer).
  static const String addCollection = '/add-collection';

  /// Screen to manage routes.
  static const String routes = '/routes';

  /// Generates a [Route] for the given [RouteSettings].
  ///
  /// Unknown routes display a simple "No route defined" message.
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());

      case home:
        return MaterialPageRoute(builder: (_) => const HomeScreen());

      case addCustomer:
        return MaterialPageRoute(builder: (_) => const AddCustomerScreen());

      case editCustomer:
        return MaterialPageRoute(
          builder: (_) => const AddCustomerScreen(),
          settings: settings,
        );

      case customerDetail:
        final customerId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => CustomerDetailScreen(customerId: customerId),
        );

      case addCollection:
        final customerId = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) =>
              CollectionScreen(preselectedCustomerId: customerId),
        );

      case routes:
        return MaterialPageRoute(builder: (_) => const RouteScreen());

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}
