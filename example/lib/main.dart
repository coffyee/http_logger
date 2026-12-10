import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_http_logger/flutter_http_logger.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HTTP Logger Example',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HttpLoggerExample(),
    );
  }
}

class HttpLoggerExample extends StatefulWidget {
  const HttpLoggerExample({super.key});

  @override
  State<HttpLoggerExample> createState() => _HttpLoggerExampleState();
}

class _HttpLoggerExampleState extends State<HttpLoggerExample> {
  String _response = "No response yet";

  @override
  void initState() {
    super.initState();
    // Start the HTTP Logger server
    HttpLog.startServer(context);
  }

  // Function to make a simple GET request
  Future<void> _makeGetRequest() async {
    var url = 'https://jsonplaceholder.typicode.com/posts/1';
    var headers = {"Content-Type": "application/json"};

    // Capture start time
    final startTime = DateTime.now();

    // Log the GET request and response before getting response
    HttpLog.sendLog(
      id: startTime.millisecondsSinceEpoch,
      method: "GET",
      url: url,
      header: headers,
    );

    // Make the HTTP GET request
    var response = await http.get(Uri.parse(url), headers: headers);

    await Future.delayed(Duration(seconds: 5));

    // Capture end time
    final endTime = DateTime.now();

    // Log the GET request and response after getting response from api
    HttpLog.sendLog(
      id: startTime.millisecondsSinceEpoch,
      method: "GET",
      url: url,
      header: headers,
      statusCode: response.statusCode,
      duration: endTime.difference(startTime).inMilliseconds,
      response: response.body,
    );

    setState(() {
      _response = response.body;
    });
  }

  // Function to make a simple GET request : Method 2
  Future<void> _makeGetRequest2() async {
    var url = 'https://jsonplaceholder.typicode.com/posts/1';
    var headers = {"Content-Type": "application/json"};

    final response = await HttpLog.run<http.Response>(
      method: "GET",
      url: url,
      header: headers,
      function: () => http.get(Uri.parse(url), headers: headers),
      statusCode: (r) => r.statusCode,
      resBody: (r) => r.body,
    );

    setState(() {
      _response = response.body;
    });
  }

  // Function to make a simple POST request
  Future<void> _makePostRequest() async {
    var url = 'https://jsonplaceholder.typicode.com/posts';
    var headers = {"Content-Type": "application/json"};
    var requestBody = '{"title": "foo", "body": "bar", "userId": 1}';

    // Capture start time
    final startTime = DateTime.now();

    // Log the POST request and response before getting response
    HttpLog.sendLog(
      id: startTime.millisecondsSinceEpoch,
      method: "POST",
      url: url,
      header: headers,
      request: requestBody,
    );

    // Make the HTTP POST request
    var response = await http.post(
      Uri.parse(url),
      headers: headers,
      body: requestBody,
    );

    // Capture end time
    final endTime = DateTime.now();

    // Log the POST request and response after getting response from api
    HttpLog.sendLog(
      id: startTime.millisecondsSinceEpoch,
      method: "POST",
      url: url,
      header: headers,
      request: requestBody,
      statusCode: response.statusCode,
      duration: endTime.difference(startTime).inMilliseconds,
      response: response.body,
    );

    setState(() {
      _response = response.body;
    });
  }

  // PUT / DELETE requests to try the method filter in the log viewer.
  Future<void> _makeRequest(String method) async {
    var url = 'https://jsonplaceholder.typicode.com/posts/1';
    var headers = {"Content-Type": "application/json"};
    var requestBody = '{"id": 1, "title": "updated"}';

    final response = await HttpLog.run<http.Response>(
      method: method,
      url: url,
      header: headers,
      request: method == 'PUT' ? requestBody : null,
      function:
          () =>
              method == 'PUT'
                  ? http.put(
                    Uri.parse(url),
                    headers: headers,
                    body: requestBody,
                  )
                  : http.delete(Uri.parse(url), headers: headers),
      statusCode: (r) => r.statusCode,
      resBody: (r) => r.body,
    );

    setState(() {
      _response = response.body;
    });
  }

  // Fires the same call repeatedly, like a polling endpoint. Use the
  // viewer's Exclude filter (e.g. "comments") to hide this noise.
  Future<void> _makeRepeatedRequests() async {
    for (var i = 0; i < 5; i++) {
      var url = 'https://jsonplaceholder.typicode.com/comments?postId=1';
      await HttpLog.run<http.Response>(
        method: "GET",
        url: url,
        function: () => http.get(Uri.parse(url)),
        statusCode: (r) => r.statusCode,
        resBody: (r) => r.body,
      );
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('HTTP Logger Example')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ElevatedButton(
              onPressed: _makeGetRequest,
              child: const Text('Make GET Request M:1'),
            ),

            ElevatedButton(
              onPressed: _makeGetRequest2,
              child: const Text('Make GET Request M:2'),
            ),

            ElevatedButton(
              onPressed: _makePostRequest,
              child: const Text('Make POST Request'),
            ),

            ElevatedButton(
              onPressed: () => _makeRequest('PUT'),
              child: const Text('Make PUT Request'),
            ),

            ElevatedButton(
              onPressed: () => _makeRequest('DELETE'),
              child: const Text('Make DELETE Request'),
            ),

            ElevatedButton(
              onPressed: _makeRepeatedRequests,
              child: const Text('Make Repeated Requests (x5)'),
            ),
            const SizedBox(height: 20),
            const Text('Response:'),
            Expanded(child: SingleChildScrollView(child: Text(_response))),
          ],
        ),
      ),
    );
  }
}
