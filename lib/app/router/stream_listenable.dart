import 'dart:async';

import 'package:flutter/foundation.dart';

/// Lets go_router's `refreshListenable` follow a bloc/cubit stream.
class StreamListenable extends ChangeNotifier {
  StreamListenable(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
