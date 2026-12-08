// Fake backend for widget tests: answers GET requests with real API responses
// saved in test/fixtures/ (see generate_fixtures.py). Unknown paths give 404.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pole_position/services/api_client.dart';

/// Fixture file for a request path, e.g. /predict/2026/23 -> predict_2026_23.json
File fixtureFor(Uri url) => File('test/fixtures/${url.path.substring(1).replaceAll('/', '_')}.json');

class FakeBackend {
  FakeBackend({this.down = false});

  /// When true every request fails like an unreachable server.
  bool down;
  final requests = <Uri>[];

  late final ApiClient api = ApiClient(baseUrl: 'http://fake', client: MockClient(_handle));

  Future<http.Response> _handle(http.Request req) async {
    requests.add(req.url);
    if (down) throw const SocketException('Connection refused');
    final f = fixtureFor(req.url);
    if (req.method != 'GET' || !f.existsSync()) {
      return http.Response(jsonEncode({'detail': 'Not in test fixtures: ${req.url.path}'}), 404);
    }
    return http.Response.bytes(f.readAsBytesSync(), 200, headers: {'content-type': 'application/json'});
  }
}
