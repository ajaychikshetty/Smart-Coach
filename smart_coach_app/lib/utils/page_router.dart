// TODO Implement this library.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
// import 'package:smart_coach/screens/landing_screen.dart' show LandingScreen;
import 'package:smart_coach/screens/home_screen.dart';
import 'package:smart_coach/screens/live_maps.dart' show LiveMapPage;
import 'package:smart_coach/screens/login_screen.dart';
import 'package:smart_coach/screens/train_page.dart' show TrainPage;

final GoRouter router = GoRouter(
  initialLocation: '/phone',
  routes: <RouteBase>[
    // GoRoute(
    //   path: '/otp',
    //   builder: (context, state) {
    //     final extra = state.extra as Map<String, dynamic>?;
    //     final phoneNumber = extra?['phoneNumber'] ?? '';

    //     return OTPScreen(phoneNumber: phoneNumber);
    //   },
    // ),
    
    GoRoute(
      path: '/phone',
      builder: (BuildContext context, GoRouterState state) =>
         LoginScreen(),
    ),
     GoRoute(
      path: '/train',
      builder: (BuildContext context, GoRouterState state) =>
         TrainPage(),
    ),
    GoRoute(
      path: '/home',
      builder: (BuildContext context, GoRouterState state) =>
          const Homescreen(),
    ),GoRoute(
      path: '/map',
      builder: (BuildContext context, GoRouterState state) =>
          const LiveMapPage(),
    ),
  ],
);