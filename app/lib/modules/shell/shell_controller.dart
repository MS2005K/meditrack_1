import 'package:get/get.dart';

/// Which bottom-navigation tab is selected, and which tabs were ever opened
/// (tabs are built lazily the first time they are visited).
class ShellController extends GetxController {
  static const home = 0;
  static const medicines = 1;
  static const appointments = 2;
  static const records = 3;
  static const assistant = 4;

  final index = home.obs;
  final visited = <int>{home}.obs;

  void goTo(int tab) {
    visited.add(tab);
    index.value = tab;
  }
}
