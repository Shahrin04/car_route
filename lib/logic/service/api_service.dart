import 'dart:convert';

import 'package:car_route/logic/service/http.dart';

class ApiService {
  final apiUrl = "https://router.project-osrm.org/route/v1";
  final HTTP http = HTTP();

  Future<ApiResponse> getRoute({
    required String profile,
    required String coordinates,
    required String options,
  }) async {
    try {
      final apiResponse = await http.get(
        "$apiUrl/$profile/$coordinates?$options",
      );
      return _processApiResponse(apiResponse);
    } catch (e) {
      ApiResponse response = ApiResponse(code: null);
      return Future.value(response);
    }
  }

  static ApiResponse _processApiResponse(dynamic apiResponse) {
    try {
      if (apiResponse.statusCode != null) {
        if (apiResponse.statusCode == 200) {
          var body = jsonDecode(apiResponse.body);
          var res = ApiResponse.fromJson(body);
          return res;
        } else {
          return ApiResponse.fromJson(jsonDecode(apiResponse.body));
        }
      } else {
        ApiResponse response = ApiResponse(code: null);
        return response;
      }
    } catch (e) {
      ApiResponse response = ApiResponse(code: null);
      return response;
    }
  }
}

class ApiResponse {
  String? code;
  dynamic routes;

  ApiResponse({this.code, this.routes});

  factory ApiResponse.fromJson(Map<String, dynamic> json) => ApiResponse(
    code: json['code']?.toString().toLowerCase(),
    routes: json['routes'],
  );
}
