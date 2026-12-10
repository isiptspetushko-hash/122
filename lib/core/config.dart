const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8080/api',
);

/// When true, the app serves local demo data instead of calling the API.
/// Used for GitHub Pages demos where mixed HTTP/HTTPS content is blocked.
const useDemoData = bool.fromEnvironment('USE_DEMO_DATA', defaultValue: false);

const apiConnectTimeout = Duration(seconds: 10);
const apiReceiveTimeout = Duration(seconds: 15);
const apiRetryCount = 3;
