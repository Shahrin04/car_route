import 'package:car_route/logic/provider/map_provider.dart';
import 'package:car_route/logic/service/connectivity_service.dart';
import 'package:car_route/pages/home_page.dart';
import 'package:car_route/widgets/flutter_map.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MapProvider()),
        StreamProvider<ConnectivityResult>(
          create: (_) => ConnectivityService().connectionStatusStream,
          initialData: ConnectivityResult.none,
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Car Route',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const HomePage(), // Root route
          '/map': (context) => const FlutterMapWidget(),
        },
      ),
    );
  }
}
