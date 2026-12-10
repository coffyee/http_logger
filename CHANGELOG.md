## 2.0.0

* Redesigned the browser log viewer with a cleaner, more professional layout.
* Added light and dark mode (light by default), with a toggle that is remembered.
* Added method filters (GET, POST, PUT, PATCH, DELETE and custom methods) and status filters (Pending, 2xx, 3xx, 4xx, 5xx).
* Added Include / Exclude URL filters to hide noisy, repeated API calls, plus a one-click "Hide endpoint" action.
* Request and response are now shown on separate tabs, with syntax-highlighted JSON.
* Copy URL, headers, request, status, duration or response individually, or use "Copy all" with selectable fields. Added "Copy as cURL".
* Added keyboard shortcuts (`/` to filter, `↑` / `↓` to navigate) and automatic reconnect when the app restarts.
* Improved readability with larger text and higher-contrast colors.
* Fixed non-ASCII characters being garbled in the log viewer (page is now served as UTF-8).
* Fixed request/response bodies containing HTML or `</script>` breaking the log viewer.
* Fixed a memory leak where closed browser tabs kept receiving log updates.
* Added a `/logs.json` endpoint that returns the current logs.

## 1.1.2

* Exception Response update.

## 1.1.1

* Bug fixed.

## 1.1.0

* Feature updated.

## 1.0.9

* Package version updated.

## 1.0.8

* Improved IP address entry for emulator usage.

## 1.0.7

* Desktop Applications added for mac and windows.

## 1.0.6

* Bug fixed.

## 1.0.5

* Bug fixed.

## 1.0.4

* Bug fixed.

## 1.0.3

* Bug fixed.

## 1.0.2

* Runs also in Android emulators now.

## 1.0.1

* Added better functionality for copying data.

## 1.0.0

* Added feature for auto-updating HTTP requests on the log list.

## 0.0.7

* Improved the browser UI for better log display and usability.

## 0.0.6

* Improved the browser UI for better log display and usability.

## 0.0.5

* Improved the browser UI for better log display and usability.

## 0.0.4

* Added response duration logging to track the time taken for each HTTP response.

## 0.0.3

* Fixed common issues related to wildcard identifier warnings in the `Navigator.pop()` method.
* Improved example code for better clarity on usage.

## 0.0.2

* Updated the example to include both GET and POST requests.
* Demonstrated the usage of `HttpLog.startServer(context)` and `HttpLog.sendLog()` functions for logging HTTP requests and responses.

## 0.0.1

* Initial release of the `http_logger` package with basic logging functionality for HTTP requests and responses.
