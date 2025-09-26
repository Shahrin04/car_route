import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:developer' as d; // d.log is useful for debugging

class ConnectivityService {
  final StreamController<ConnectivityResult> _connectionStatusController =
      StreamController<ConnectivityResult>.broadcast();

  Stream<ConnectivityResult> get connectionStatusStream =>
      _connectionStatusController.stream;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  ConnectivityService() {
    try {
      Connectivity().checkConnectivity().then((
        List<ConnectivityResult> result,
      ) {
        if (result.isNotEmpty) {
          _connectionStatusController.add(result.first);
        } else {
          _connectionStatusController.add(ConnectivityResult.none);
        }
      });

      _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
        (List<ConnectivityResult> result) {
          if (result.isNotEmpty) {
            _connectionStatusController.add(result.first);
          } else {
            _connectionStatusController.add(ConnectivityResult.none);
          }
        },
        onError: (e) {
          d.log("Error listening to connectivity changes: $e");
        },
      );
    } on Exception catch (e) {
      String msg =
          "Error::ConnectivityService::ConnectivityService: ${e.toString()}";
      d.log(msg);
    }
  }

  //---

  void dispose() {
    try {
      _connectivitySubscription?.cancel();
      _connectionStatusController.close();
    } on Exception catch (e) {
      String msg = "Error::ConnectivityService::dispose: ${e.toString()}";
      d.log(msg);
    }
  }
}
