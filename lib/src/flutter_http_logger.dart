import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_http_logger/src/share_pref.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'ip_dia.dart';
import 'log_viewer_html.dart';

/// A class for logging HTTP requests and responses in real-time.
///
/// The `HttpLog` class allows you to start a local server to view logs in a
/// web browser. It supports sending logs for GET, POST, and POST_FILE requests.
class HttpLog {
  static bool _disableLogs = false;

  /// Stores the list of logs as a map.
  static final List<Map<String, dynamic>> _logs = [];

  /// The IP address of the device.
  static String? ipAddress;

  /// The HTTP server [_server] instance used for logging.
  // static HttpServer? _server;

  /// A controller where [_syncController] can be listened to more than once.
  static final _syncController = StreamController<String>.broadcast();

  static WebSocketChannel? _channel;

  /// Retrieves the device's IP address for IPv4.
  ///
  /// This method is used internally to fetch the local IP address, which is used
  /// to host the logging server.
  static Future<String?> _myIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: true,
      );
      // Filter for common local network IPs (e.g., 192.168.*, 10.*, 172.*)
      final localIps = interfaces
          .expand((e) => e.addresses)
          .where(
            (a) => a.address.startsWith('192.') || a.address.startsWith('10.'),
            // || a.address.startsWith('172.')
          )
          .map((a) => a.address)
          .toList();

      if (localIps.isNotEmpty) {
        if (localIps.any(((e) => e.startsWith('192.')))) {
          return localIps.firstWhere(
            ((e) => e.startsWith('192.')),
          ); // Return the first valid local IP
        } else {
          return localIps.first;
        }
      }
    } catch (e) {
      // Handle IP fetch error
      // print('192.. IP is not found $e');
    }
    return null;
  }

  static bool get _isRealDevice => ipAddress?.startsWith('192.') ?? false;

  /// Starts the HTTP logging server on the device.
  ///
  /// The [context] parameter is required to show a dialog with the local server URL.
  /// If [isSandbox] is set to `true`, the server will run in sandbox mode.
  static void startServer(
    BuildContext context, {
    final bool isSandbox = true,
    final String? cusIPForEmu,
  }) async {
    _disableLogs = !isSandbox;

    if (_disableLogs) return;

    ipAddress = await _myIp();

    if (ipAddress == null || ipAddress!.isEmpty) {
      _disableLogs = true;
      return;
    }

    try {
      final urlCltr = TextEditingController(text: cusIPForEmu ?? '192.168.1.');

      final isRealDevice = _isRealDevice;

      if (isRealDevice) {
        final handler = Cascade().add(_serveLogs).add(
          webSocketHandler((WebSocketChannel webSocket, _) {
            final subscription = _syncController.stream.listen(
              webSocket.sink.add,
            );
            // Stop forwarding logs once the browser tab disconnects.
            webSocket.stream.listen(
              (_) {},
              onDone: subscription.cancel,
              onError: (_) => subscription.cancel(),
            );
          }),
        ).handler;

        final _server = await serve(
          handler,
          ipAddress ?? InternetAddress.anyIPv4,
          9090,
        );

        // log('HTTP Logger server running on http://${server.address.address}:${server.port}');
        urlCltr.text = "http://${_server.address.address}:${_server.port}/logs";
      } else {
        if (cusIPForEmu?.isNotEmpty ?? false) {
          _setEmuDevice(urlCltr, false, context);
        } else {
          final _urllocal = await SharedPref.getUrl;

          if (_urllocal.isNotEmpty) {
            urlCltr.text = _urllocal;
            _setEmuDevice(urlCltr, false, context);
          }
        }
      }

      await showDialog(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (BuildContext context) {
          return IpDialog(urlCltr: urlCltr, isRealDevice: isRealDevice);
        },
      ).then((_) {
        _setEmuDevice(urlCltr, isRealDevice, context);
      });
    } catch (e) {
      _disableLogs = true;
      return;
    }
  }

  // static bool _isEmuConnected = false;

  static void _setEmuDevice(
    TextEditingController urlCltr,
    bool isRealDevice,
    BuildContext context,
  ) {
    if (!isRealDevice) {
      try {
        if (!urlCltr.text.trim().endsWith('.')) {
          SharedPref.setUrl = urlCltr.text;
          final url = 'ws://${urlCltr.text}:9090';
          _channel = WebSocketChannel.connect(Uri.parse(url));
          // _isEmuConnected = true;
        }
      } on SocketException catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.message}'),
            duration: const Duration(seconds: 3),
          ),
        );
        _channel = null;
      } catch (e) {
        _channel = null;
      }
    }
    // print(url);
  }

  // static void endServer() {
  //   if (_channel != null) {
  //     _channel?.sink.close();
  //   } else {
  //     _syncController.close();
  //   }
  // }

  static Response _serveLogs(Request request) {
    // print(request.url.path);
    if (request.url.path == 'logs') {
      return Response.ok(
        _generateHtmlContent(),
        headers: {'Content-Type': 'text/html; charset=utf-8'},
      );
    } else if (request.url.path == 'logs.json') {
      return Response.ok(
        logsJson,
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );
    } else if (request.url.path == 'clear_logs' && request.method == 'POST') {
      clearLogs();
      return Response.ok('Logs cleared successfully');
    }
    return Response.notFound('Not found');
  }

  static Future<T> run<T>({
    required String method,
    required String url,
    Map<String, String>? header,
    Object? request,
    required Future<T> Function() function,
    int Function(T r)? statusCode,
    String? Function(T r)? resBody,
  }) async {
    final startTime = DateTime.now();
    final id = startTime.millisecondsSinceEpoch;

    // Log request
    sendLog(id: id, method: method, url: url, header: header, request: request);

    try {
      final response = await function();
      final endTime = DateTime.now();

      sendLog(
        id: id,
        method: method,
        url: url,
        header: header,
        request: request,
        statusCode: statusCode?.call(response),
        duration: endTime.difference(startTime).inMilliseconds,
        response: resBody?.call(response),
      );

      return response;
    } catch (e) {
      final endTime = DateTime.now();

      sendLog(
        id: id,
        method: method,
        url: url,
        header: header,
        request: request,
        statusCode: 503,
        duration: endTime.difference(startTime).inMilliseconds,
        response: json.encode({
          "error": "Network error",
          "message": e.toString(),
        }),
      );

      rethrow;
    }
  }

  /// Logs HTTP request and response details.
  ///
  /// The [method] represents the HTTP method (GET, POST, etc.). The [url] is the
  /// target URL for the request. Optionally, you can provide [header], [request]
  /// payload, [statusCode], [duration] and [response].
  static void sendLog({
    int? id,
    required String method,
    required String url,
    Map<String, String>? header,
    Object? request,
    int? statusCode,
    int? duration,
    Object? response,
  }) {
    if (_disableLogs) return;

    Object? request0;
    Object? response0;

    try {
      if (request != null) {
        if (request is String && request.isNotEmpty) {
          request0 = json.decode(request);
        } else {
          request0 = request;
        }
      }
    } catch (e) {
      request0 = request.toString();
    }

    try {
      if (response != null) {
        if (response is String && response.isNotEmpty) {
          response0 = json.decode(response);
        } else {
          response0 = response;
        }
      }
    } catch (e) {
      response0 = response.toString();
    }
    final log = {
      'method': method,
      'url': url,
      'header': header,
      'request': request0,
      'status': statusCode ?? 'pending',
      'duration': duration ?? 'pending ',
      'response': response0,
    };

    id ??= DateTime.now().millisecondsSinceEpoch;

    if (_channel != null && !_isRealDevice) {
      _channel!.sink.add(json.encode({
        'type': 'update',
        'log': {'id': id, ...log},
      }));
    } else {
      _syncController.add(
        json.encode({
          'type': 'update',
          'log': {'id': id, ...log},
        }),
      );
      final index = _logs.indexWhere((e) => e['id'] == id);

      if (index != -1) {
        // ✅ Update existing log
        _logs[index] = {..._logs[index], ...log};
      } else {
        // ✅ Create new log (first call)
        _logs.add({'id': id, ...log});
      }
    }
  }

  /// Returns the logs in JSON format.
  static String get logsJson => jsonEncode(_logs.reversed.toList());

  /// Clears all stored logs.
  static bool clearLogs() {
    _logs.clear();
    return true;
  }

  /// Generates HTML content for the log display in the browser.
  ///
  /// The current logs are embedded so the page renders instantly. `<` is
  /// escaped so a body containing `</script>` cannot break out of the script.
  static String _generateHtmlContent() {
    final safeLogs = logsJson.replaceAll('<', r'\u003c');
    return logViewerHtml.replaceFirst(logViewerLogsPlaceholder, safeLogs);
  }
}
