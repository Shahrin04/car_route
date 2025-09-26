import 'dart:developer' as d;

import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class MapProvider with ChangeNotifier {
  Position? _position;
  double _lat = 0;
  double _lng = 0;

  Position? get position => _position;
  double get lat => _lat;
  double get lng => _lng;

  Future<bool> locatePosition() async {
    try {
      if (await Permission.locationWhenInUse.request().isGranted) {
        Position pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
        _position = pos;
        _lat = pos.latitude;
        _lng = pos.longitude;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      String msg = "Error::MapProvider::locatePosition: ${e.toString()}";
      d.log(msg);
      return false;
    }
  }

  void setLocationPosition(double lat, double lng) {
    try {
      _lat = lat;
      _lng = lng;
      notifyListeners();
    } on Exception catch (e) {
      String msg = "Error::MapProvider::setLocationPosition: ${e.toString()}";
      d.log(msg);
    }
  }
}
