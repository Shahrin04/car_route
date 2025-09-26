import 'dart:developer' as d;
import 'package:car_route/logic/constants/strings.dart';
import 'package:car_route/widgets/custom_elevated_button.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late SharedPreferences prefs;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      await initData();
    });
  }

  Future<void> initData() async {
    try {
      prefs = await SharedPreferences.getInstance();

      if (prefs.containsKey(DEST_LAT) && prefs.containsKey(DEST_LNG)) {
        if (prefs.getDouble(DEST_LAT) != null &&
            prefs.getDouble(DEST_LNG) != null) {
          if (mounted) Navigator.pushNamed(context, '/map');
          return;
        }
      }
    } on Exception catch (e) {
      String msg = "Error::HomePage::initData: ${e.toString()}";
      d.log(msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF82dc9e), Color(0xFF3cbe9f)],
            ),
          ),
          child: CustomElevatedButton(
            buttonText: 'Where you want to go?',
            icon: Icons.location_on,
            onPressed: () => Navigator.pushNamed(context, '/map'),
          ),
        ),
      ),
    );
  }
}
