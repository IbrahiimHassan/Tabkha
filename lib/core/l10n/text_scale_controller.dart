import 'package:flutter/widgets.dart';

/// Large-text accessibility toggle. Provide with ChangeNotifierProvider and
/// wrap the app's MaterialApp.builder with [wrap].
class TextScaleController extends ChangeNotifier {
  bool _large = false;
  bool get isLarge => _large;
  double get factor => _large ? 1.3 : 1.0;

  void toggle() => setLarge(!_large);

  void setLarge(bool value) {
    if (_large == value) return;
    _large = value;
    notifyListeners();
  }

  /// Usage: MaterialApp(builder: (c, child) => controller.wrap(c, child!))
  Widget wrap(BuildContext context, Widget child) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(factor),
      ),
      child: child,
    );
  }
}
