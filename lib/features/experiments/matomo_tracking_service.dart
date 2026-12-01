import 'dart:convert';
import 'dart:io';
import 'dart:math';

enum ExperimentVariant { control, experimental }

class MatomoExperimentEvent {
  final String experimentId;
  final ExperimentVariant variant;
  final String eventName;
  final String platform;
  final String buildVersion;
  final String attemptId;
  final DateTime timestamp;
  final Map<String, dynamic>? payload;

  const MatomoExperimentEvent({
    required this.experimentId,
    required this.variant,
    required this.eventName,
    required this.platform,
    required this.buildVersion,
    required this.attemptId,
    required this.timestamp,
    this.payload,
  });
}

/// Sends To-Be experiment events to Matomo Cloud via the HTTP Tracking API.
class MatomoTrackingService {
  static const String _trackerEndpoint =
      'https://electrolinkexp.matomo.cloud/matomo.php';
  static const String _siteId = '1';
  static const String _buildVersion = 'to-be-1.0.0';

  final Map<String, String> _attemptIds = {};
  final List<MatomoExperimentEvent> eventsLog = [];
  final Random _random = Random();

  String getOrCreateAttemptId(String experimentId) {
    return _attemptIds.putIfAbsent(experimentId, () {
      final suffix = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
      return '${experimentId.toLowerCase()}-$suffix';
    });
  }

  Future<MatomoExperimentEvent> track({
    required String experimentId,
    required ExperimentVariant variant,
    required String eventName,
    required String attemptId,
    Map<String, dynamic>? payload,
  }) async {
    final event = MatomoExperimentEvent(
      experimentId: experimentId,
      variant: variant,
      eventName: eventName,
      platform: 'android',
      buildVersion: _buildVersion,
      attemptId: attemptId,
      timestamp: DateTime.now().toUtc(),
      payload: payload,
    );
    eventsLog.insert(0, event);

    final eventPayload = jsonEncode({
      'experiment_id': experimentId,
      'variant': variant.name,
      'platform': 'android',
      'build_version': _buildVersion,
      'attempt_id': attemptId,
      if (payload != null) ...payload,
    });

    final uri = Uri.parse(_trackerEndpoint).replace(queryParameters: {
      'idsite': _siteId,
      'rec': '1',
      'apiv': '1',
      'e_c': 'Experiment:$experimentId',
      'e_a': '$eventName:${variant.name}',
      'e_n': eventPayload,
    });

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final request = await client.getUrl(uri);
      final response = await request.close();
      await response.drain<void>();
    } catch (_) {
      // Non-blocking telemetry: UI flow continues even if offline.
    } finally {
      client.close();
    }

    return event;
  }
}
