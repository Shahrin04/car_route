import 'dart:async';
import 'dart:developer' as d;

import 'package:car_route/logic/constants/strings.dart';
import 'package:car_route/logic/provider/map_provider.dart';
import 'package:car_route/logic/service/api_service.dart';
import 'package:car_route/widgets/custom_elevated_button.dart';
import 'package:car_route/widgets/custom_floating_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class FlutterMapWidget extends StatefulWidget {
  const FlutterMapWidget({super.key});

  @override
  State<FlutterMapWidget> createState() => _FlutterMapWidgetState();
}

class _FlutterMapWidgetState extends State<FlutterMapWidget> {
  final MapController mapController = MapController();
  late ApiService apiService;
  late ConnectivityResult connectionStatus;
  late SharedPreferences prefs;

  LatLng? destinationLocation;
  LatLng? currentLocation;
  LatLng? selectLocation;

  String? routeDistance;
  String? routeDuration;

  bool loading = true;
  bool selectCurrentLocationTapped = false;
  bool selectDestinationTapped = false;
  bool _isMapReady = false;
  bool showRoute = false;

  double bottomSheetContainerHeight = 180;

  List<LatLng> routePoints = [];

  @override
  void initState() {
    super.initState();
    apiService = ApiService();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      await initData();
    });
  }

  @override
  void dispose() {
    mapController.dispose();
    super.dispose();
  }

  Future<void> initData() async {
    try {
      prefs = await SharedPreferences.getInstance();

      // --- Check for Saved Current Location ---
      // Check if the keys for Current Location (Latitude and Longitude) exist in SharedPreferences
      if (prefs.containsKey(CUR_LAT) && prefs.containsKey(CUR_LNG)) {
        if (prefs.getDouble(CUR_LAT) != null &&
            prefs.getDouble(CUR_LNG) != null) {
          // Retrieve and set the 'currentLocation' LatLng object
          currentLocation = LatLng(
            prefs.getDouble(CUR_LAT)!,
            prefs.getDouble(CUR_LNG)!,
          );

          // Mark the flag indicating a current location was successfully loaded from storage
          selectCurrentLocationTapped = true;
        }
      }

      // --- Check for Saved Destination Location ---
      // Check if the keys for Destination Location (Latitude and Longitude) exist in SharedPreferences
      if (prefs.containsKey(DEST_LAT) && prefs.containsKey(DEST_LNG)) {
        if (prefs.getDouble(DEST_LAT) != null &&
            prefs.getDouble(DEST_LNG) != null) {
          // Retrieve and set the 'destinationLocation' LatLng object
          destinationLocation = LatLng(
            prefs.getDouble(DEST_LAT)!,
            prefs.getDouble(DEST_LNG)!,
          );
          // Mark the flag indicating a destination was successfully loaded from storage
          selectDestinationTapped = true;
        }

        // If both start and end locations were loaded from storage, draw the route
        if (selectCurrentLocationTapped && selectDestinationTapped) {
          await _handleTap(destinationLocation!);
        }
      }

      // --- Final Map Initialization Logic ---
      if (!selectCurrentLocationTapped && !selectDestinationTapped) {
        // If neither a current nor a destination location was loaded,
        // fetch the user's current live location.
        await getUserLatLng();
      } else if (_isMapReady) {
        // Move the map camera to the loaded current location
        mapController.move(currentLocation!, 18.0);
      }

      loading = false;
      if (mounted) setState(() {});
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::initData: ${e.toString()}";
      d.log(msg);

      // Update the UI if the widget is still mounted
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> getUserLatLng() async {
    try {
      loading = true;
      if (mounted) setState(() {});

      // Access the MapProvider to get the device's current location
      bool result = await context.read<MapProvider>().locatePosition();

      if (!mounted) return;

      if (result) {
        Position? position = context.read<MapProvider>().position;
        if (position != null && _isMapReady) {
          // Create a LatLng object for the map using the retrieved position data.
          currentLocation = LatLng(position.latitude, position.longitude);
          selectLocation = currentLocation;

          // Save the new current location to local storage
          await prefs.setDouble(CUR_LAT, currentLocation!.latitude);
          await prefs.setDouble(CUR_LNG, currentLocation!.longitude);

          if (selectDestinationTapped) {
            // If a destination was previously selected, re-calculate and draw the route
            // from the new current location.
            await _handleTap(destinationLocation!);
          }
          if (_isMapReady) mapController.move(currentLocation!, 18.0);
        }
      } else if (currentLocation == null) {
        // If No location could be retrieved, default to Dhaka, Bangladesh
        currentLocation = LatLng(23.8103, 90.4125);
        selectLocation = currentLocation;
      }

      if (mounted) {
        loading = false;
        setState(() {});
      }
    } on Exception catch (e) {
      loading = false;
      setState(() {});
      String msg = "Error::FlutterMapWidget::getUserLatLng: ${e.toString()}";
      d.log(msg);
    }
  }

  Future<void> _handleTap(LatLng point) async {
    try {
      destinationLocation = point;
      showRoute = false;
      routePoints = [];
      routeDistance = null;
      routeDuration = null;
      if (mounted) setState(() {});

      await _showRoute();
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::_handleTap: ${e.toString()}";
      d.log(msg);
    }
  }

  Future<void> _showRoute() async {
    try {
      // Ensure both the current location and destination have been successfully set.
      if (currentLocation == null || destinationLocation == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please set current location and destination'),
          ),
        );
        // Exit the function early as the route cannot be calculated.
        return;
      }

      loading = true;
      if (mounted) setState(() {});

      // Call the core function to communicate with the OSRM routing service
      // to get the polyline coordinates, distance, and duration for the route.
      await _getRouteFromOSRM();

      loading = false;
      if (mounted) setState(() {});
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::_showRoute: ${e.toString()}";
      d.log(msg);

      // Notify the user that the route calculation failed via a SnackBar.
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to get route')));

        loading = false;
        setState(() {});
      }
    }
  }

  Future<void> _getRouteFromOSRM() async {
    try {
      // If either the start or end location is missing, exit the function immediately.
      if (currentLocation == null || destinationLocation == null) return;
      // Define the desired routing profile (driving, walking, cycling).
      final String profile = 'driving';

      // Format the coordinates string as required by the OSRM API.
      final String coordinates =
          '${currentLocation!.longitude},${currentLocation!.latitude};${destinationLocation!.longitude},${destinationLocation!.latitude}';

      // Define API options: 'overview=full' for detailed geometry and 'geometries=geojson' for easy parsing.
      final String options = 'overview=full&geometries=geojson';

      // Call the service layer to fetch the route data from the OSRM endpoint.
      ApiResponse response = await apiService.getRoute(
        profile: profile,
        coordinates: coordinates,
        options: options,
      );

      // Check for success: API returns 'ok' code AND the 'routes' list is not null and not empty.
      if (response.code == 'ok' &&
          (response.routes != null && response.routes.isNotEmpty)) {
        // Extract the primary route object (OSRM returns an array of routes).
        final route = response.routes[0];
        final geometry = route['geometry'];

        // Extract the raw coordinates list from the GeoJSON geometry.
        final coordinates = geometry['coordinates'] as List;

        double? distance = route['distance'] == null
            ? null
            : double.parse(route['distance'].toString());
        double? duration = route['duration'] == null
            ? null
            : double.parse(route['duration'].toString());

        // Convert raw OSRM coordinates into a List of LatLng objects.
        List<LatLng> points = coordinates.map((coord) {
          return LatLng(coord[1] as double, coord[0] as double);
        }).toList();

        // Store the processed points for drawing the Polyline on the map.
        routePoints = points;
        showRoute = true;

        // Format and store the distance in kilometers.
        if (distance != null) {
          routeDistance = '${(distance / 1000).toStringAsFixed(1)} km';
        }
        // Format and store the duration in minutes.
        if (duration != null) {
          routeDuration = '${(duration / 60).toStringAsFixed(0)} min';
        }

        if (mounted) setState(() {});
        // Adjust the map camera to focus on the entire calculated route.
        _fitBounds();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Sorry, Unable to find route',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } on Exception catch (e) {
      String msg =
          "Error::FlutterMapWidget::_getRouteFromOSRM: ${e.toString()}";
      d.log(msg);

      // Reset flags to ensure no infinite loading state, though loading is usually
      showRoute = false;
      loading = false;

      if (mounted) setState(() {});
    }
  }

  void _fitBounds() {
    try {
      if (routePoints.isEmpty) return;

      final bounds = LatLngBounds.fromPoints(routePoints);
      mapController.fitCamera(
        CameraFit.bounds(bounds: bounds, padding: EdgeInsets.all(50)),
      );
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::_fitBounds: ${e.toString()}";
      d.log(msg);
    }
  }

  void _zoomIn() {
    try {
      final currentZoom = mapController.camera.zoom;
      final newZoom = currentZoom + 1;

      if (_isMapReady) mapController.move(mapController.camera.center, newZoom);
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::_zoomIn: ${e.toString()}";
      d.log(msg);
    }
  }

  void _zoomOut() {
    try {
      final currentZoom = mapController.camera.zoom;
      final newZoom = currentZoom - 1;

      if (_isMapReady) mapController.move(mapController.camera.center, newZoom);
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::_zoomOut: ${e.toString()}";
      d.log(msg);
    }
  }

  Future<void> selectCurrentLocation() async {
    try {
      if (!loading && currentLocation != null) {
        selectCurrentLocationTapped = true;
        currentLocation = selectLocation;

        await prefs.setDouble(CUR_LAT, currentLocation!.latitude);
        await prefs.setDouble(CUR_LNG, currentLocation!.longitude);

        if (selectDestinationTapped) {
          await _handleTap(destinationLocation!);
        }

        if (mounted) setState(() {});
      }
    } on Exception catch (e) {
      String msg =
          "Error::FlutterMapWidget::selectCurrentLocation: ${e.toString()}";
      d.log(msg);
    }
  }

  Future<void> selectDestination() async {
    try {
      if (!loading) {
        selectDestinationTapped = true;
        if (mounted) setState(() {});

        await prefs.setDouble(DEST_LAT, selectLocation!.latitude);
        await prefs.setDouble(DEST_LNG, selectLocation!.longitude);

        await _handleTap(
          LatLng(selectLocation!.latitude, selectLocation!.longitude),
        );
      }
    } on Exception catch (e) {
      String msg =
          "Error::FlutterMapWidget::selectDestination: ${e.toString()}";
      d.log(msg);
    }
  }

  //========= Widgets =========//

  Widget mapWidget() {
    try {
      return FlutterMap(
        mapController: mapController,
        options: MapOptions(
          initialCenter: currentLocation ?? LatLng(23.8103, 90.4125),
          initialZoom: 18.0,
          onMapReady: () {
            _isMapReady = true;
            if (mounted) setState(() {});
          },
          onMapEvent: (event) {
            if (event is MapEventMoveEnd) {
              selectLocation = event.camera.center;
            }
          },
        ),

        children: [
          TileLayer(
            urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
            userAgentPackageName: 'car_route',
          ),

          if (showRoute && routePoints.isNotEmpty)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: routePoints,
                  color: Colors.green,
                  strokeWidth: 4.0,
                ),
              ],
            ),

          if (currentLocation != null)
            CircleLayer(
              circles: [
                CircleMarker(
                  point: LatLng(
                    currentLocation!.latitude,
                    currentLocation!.longitude,
                  ),
                  radius: 10,
                  // ignore: deprecated_member_use
                  color: Colors.blue.withOpacity(0.7),
                  borderColor: Colors.white,
                  borderStrokeWidth: 2,
                ),
              ],
            ),

          if (destinationLocation != null)
            MarkerLayer(
              markers: [
                Marker(
                  width: 80.0,
                  height: 80.0,
                  point: destinationLocation!,
                  child: Column(
                    children: [
                      Icon(
                        Icons.location_on,
                        // ignore: deprecated_member_use
                        color: Colors.red.withOpacity(0.7),
                        size: 40,
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      );
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::mapWidget: ${e.toString()}";
      d.log(msg);
      return const SizedBox();
    }
  }

  Widget floatingButtons() {
    try {
      return Positioned(
        bottom: (bottomSheetContainerHeight + 20),
        right: 10,
        child: Column(
          children: [
            CustomFloatingButton(
              onPressed: () async => await getUserLatLng(),
              heroTag: 'currentLocation',
              icon: Icons.my_location,
            ),

            const SizedBox(height: 8),

            CustomFloatingButton(
              onPressed: _zoomIn,
              heroTag: 'zoomIn',
              icon: Icons.add,
            ),

            const SizedBox(height: 8),

            CustomFloatingButton(
              onPressed: _zoomOut,
              heroTag: 'zoomOut',
              icon: Icons.remove,
            ),
          ],
        ),
      );
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::floatingButtons: ${e.toString()}";
      d.log(msg);
      return const SizedBox();
    }
  }

  Widget locationSelector() {
    try {
      return Center(
        child: Padding(
          padding: EdgeInsets.only(bottom: 40),
          child: Icon(
            Icons.location_on,
            // ignore: deprecated_member_use
            color: Colors.black.withOpacity(0.7),
            size: 50,
          ),
        ),
      );
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::locationSelector: ${e.toString()}";
      d.log(msg);
      return const SizedBox();
    }
  }

  Widget infoWidget() {
    try {
      return Positioned(
        top: 15,
        left: 10,
        right: 10,
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Row(
                  children: [
                    // ignore: deprecated_member_use
                    Icon(
                      Icons.straighten,
                      // ignore: deprecated_member_use
                      color: Colors.black.withOpacity(0.7),
                    ),
                    SizedBox(width: 4),
                    Text('Distance: $routeDistance'),
                  ],
                ),
                Row(
                  children: [
                    Icon(
                      Icons.timer,
                      // ignore: deprecated_member_use
                      color: Colors.black.withOpacity(0.7),
                    ),
                    SizedBox(width: 4),
                    Text('Duration: $routeDuration'),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    } on Exception catch (e) {
      String msg = "Error::FlutterMapWidget::infoWidget: ${e.toString()}";
      d.log(msg);
      return const SizedBox();
    }
  }

  Widget customLoader() {
    return Container(
      // ignore: deprecated_member_use
      color: Colors.black.withOpacity(0.5),
      child: Center(child: CircularProgressIndicator(color: Color(0xFF82dc9e))),
    );
  }

  Widget customBottomSheetContainer() {
    return Container(
      height: bottomSheetContainerHeight,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF82dc9e), Color(0xFF3cbe9f)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomElevatedButton(
            onPressed: () async => await selectCurrentLocation(),
            buttonText: 'Select Current Location',
          ),
          const SizedBox(height: 15),
          CustomElevatedButton(
            onPressed: () async => await selectDestination(),
            buttonText: 'Select Destination',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    connectionStatus = Provider.of<ConnectivityResult>(context);
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: connectionStatus == ConnectivityResult.none
            ? Center(
                child: Text(
                  'No Internet Connection',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            : Stack(
                children: [
                  mapWidget(),

                  floatingButtons(),

                  locationSelector(),

                  if (showRoute &&
                      routeDistance != null &&
                      routeDuration != null)
                    infoWidget(),

                  if (loading) customLoader(),
                ],
              ),
        bottomSheet: connectionStatus == ConnectivityResult.none
            ? null
            : customBottomSheetContainer(),
      ),
    );
  }
}
