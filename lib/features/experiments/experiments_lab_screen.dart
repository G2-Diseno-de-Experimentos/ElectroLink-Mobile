import 'package:flutter/material.dart';
import 'matomo_tracking_service.dart';

class ExperimentsLabScreen extends StatefulWidget {
  const ExperimentsLabScreen({super.key});

  @override
  State<ExperimentsLabScreen> createState() => _ExperimentsLabScreenState();
}

class _ExperimentsLabScreenState extends State<ExperimentsLabScreen> {
  final MatomoTrackingService _matomo = MatomoTrackingService();
  ExperimentVariant _variant = ExperimentVariant.experimental;
  String _selectedMonth = 'Nov';
  int _ec05Score = 5;
  bool _ec05Understood = true;
  bool _ec12Completed = false;
  DateTime _taskStart = DateTime.now();

  static const List<Map<String, dynamic>> _consumption = [
    {'month': 'Ago', 'kwh': 310},
    {'month': 'Sep', 'kwh': 325},
    {'month': 'Oct', 'kwh': 318},
    {'month': 'Nov', 'kwh': 440},
  ];

  @override
  void initState() {
    super.initState();
    _emitExposure();
  }

  Future<void> _emitExposure() async {
    for (final expId in ['EC-01', 'EC-05', 'EC-08', 'EC-12']) {
      final attemptId = _matomo.getOrCreateAttemptId(expId);
      await _matomo.track(
        experimentId: expId,
        variant: _variant,
        eventName: 'experiment_exposed',
        attemptId: attemptId,
        payload: {'case_id': 'case-sim-01'},
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _setVariant(ExperimentVariant next) async {
    setState(() {
      _variant = next;
      _taskStart = DateTime.now();
    });
    await _emitExposure();
  }

  @override
  Widget build(BuildContext context) {
    final isExp = _variant == ExperimentVariant.experimental;
    return Scaffold(
      appBar: AppBar(
        title: const Text('ElectroLink Experiments (Matomo)'),
        actions: [
          TextButton(
            onPressed: () => _setVariant(
              isExp ? ExperimentVariant.control : ExperimentVariant.experimental,
            ),
            child: Text(isExp ? 'Experimental' : 'Control'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('EC-01 · EXP-US-001: Consumo comparativo',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (!isExp)
                    ..._consumption.map((e) => Text('${e['month']}: ${e['kwh']} kWh'))
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: _consumption.map((e) {
                        final kwh = e['kwh'] as int;
                        return Column(
                          children: [
                            Text('$kwh'),
                            Container(
                              width: 28,
                              height: kwh / 4,
                              color: kwh >= 420 ? Colors.red : Colors.blue,
                            ),
                            Text(e['month'] as String),
                          ],
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final attemptId = _matomo.getOrCreateAttemptId('EC-01');
                      await _matomo.track(
                        experimentId: 'EC-01',
                        variant: _variant,
                        eventName: 'variation_answer_submitted',
                        attemptId: attemptId,
                        payload: {
                          'elapsed_ms':
                              DateTime.now().difference(_taskStart).inMilliseconds,
                          'answer_correct': _selectedMonth == 'Nov',
                        },
                      );
                      if (mounted) setState(() {});
                    },
                    child: const Text('Confirmar variación'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('EC-05 · EXP-US-002: Alertas contextualizadas',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(isExp
                      ? 'Alerta +38% sobre promedio (Nov: 440 kWh). Acción: revisar carga.'
                      : 'Aviso: variación detectada en su consumo.'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final attemptId = _matomo.getOrCreateAttemptId('EC-05');
                      await _matomo.track(
                        experimentId: 'EC-05',
                        variant: _variant,
                        eventName: 'alert_feedback_submitted',
                        attemptId: attemptId,
                        payload: {
                          'usefulness_score': _ec05Score,
                          'understood_alert': _ec05Understood,
                        },
                      );
                      if (mounted) setState(() {});
                    },
                    child: const Text('Enviar valoración'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('EC-08 & EC-12 · Evaluación y Solicitud directa',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ElevatedButton(
                        onPressed: () async {
                          final attemptId = _matomo.getOrCreateAttemptId('EC-08');
                          await _matomo.track(
                            experimentId: 'EC-08',
                            variant: _variant,
                            eventName: 'assessment_submitted',
                            attemptId: attemptId,
                            payload: {
                              'elapsed_ms': DateTime.now()
                                  .difference(_taskStart)
                                  .inMilliseconds,
                            },
                          );
                          if (mounted) setState(() {});
                        },
                        child: const Text('Entregar evaluación (EC-08)'),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          final attemptId = _matomo.getOrCreateAttemptId('EC-12');
                          final entry = isExp ? 'alert' : 'standard_navigation';
                          await _matomo.track(
                            experimentId: 'EC-12',
                            variant: _variant,
                            eventName: 'request_started',
                            attemptId: attemptId,
                            payload: {'entry_point': entry},
                          );
                          await _matomo.track(
                            experimentId: 'EC-12',
                            variant: _variant,
                            eventName: 'request_completed',
                            attemptId: attemptId,
                            payload: {'entry_point': entry},
                          );
                          if (mounted) setState(() => _ec12Completed = true);
                        },
                        child: Text(isExp
                            ? 'Solicitar desde alerta (EC-12)'
                            : 'Ir a Solicitudes (EC-12)'),
                      ),
                    ],
                  ),
                  if (_ec12Completed)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Flujo EC-12 completado',
                          style: TextStyle(color: Colors.green)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Eventos enviados a Matomo (${_matomo.eventsLog.length})'),
        ],
      ),
    );
  }
}
