import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';
import 'objective_models.dart';

/// One short notice at a time; touches pass through to the runner.
class ObjectiveNoticeQueue extends ChangeNotifier {
  final Queue<ObjectiveNotice> _pending = Queue();
  final Set<String> _seen = {};
  ObjectiveNotice? current;
  Timer? _timer;
  void addAll(Iterable<ObjectiveNotice> notices) {
    for (final n in notices) {
      if (_seen.add(n.id)) _pending.add(n);
    }
    if (current == null && _pending.isNotEmpty) _next();
  }

  void _next() {
    current = _pending.isEmpty ? null : _pending.removeFirst();
    notifyListeners();
    if (current != null) _timer = Timer(const Duration(seconds: 2), _next);
  }

  void clear() {
    _timer?.cancel();
    _pending.clear();
    _seen.clear();
    current = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class ObjectiveNotifications extends StatelessWidget {
  const ObjectiveNotifications(this.queue, {super.key});
  final ObjectiveNoticeQueue queue;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ListenableBuilder(
      listenable: queue,
      builder: (context, _) {
        final notice = queue.current;
        if (notice == null) return const SizedBox.shrink();
        return SafeArea(
          child: Align(
            alignment: const Alignment(0, .5),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xED17243A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF6CE3D1)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    notice.title,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF6CE3D1),
                    ),
                  ),
                  Text(
                    notice.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
