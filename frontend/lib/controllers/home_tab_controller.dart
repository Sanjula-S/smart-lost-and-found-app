import 'package:flutter/foundation.dart';

class HomeTabController extends ChangeNotifier {
  int _index = 0;

  int get index => _index;

  void setIndex(int i) {
    if (i == _index || i < 0 || i > 2) return;
    _index = i;
    notifyListeners();
  }

  void goToPost() => setIndex(1);
}
