import 'package:material_ui/material_ui.dart';

class AppShadows {
  AppShadows._();

  // 0 1px 2px rgb(0 0 0 / 5%)
  static const List<BoxShadow> control = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.05),
      offset: Offset(0, 1),
      blurRadius: 2,
    ),
  ];

  // 0 2px 10px rgb(26 27 34 / 6%)
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color.fromRGBO(26, 27, 34, 0.06),
      offset: Offset(0, 2),
      blurRadius: 10,
    ),
  ];

  // 0 4px 6px -1px rgb(0 0 0 / 10%), 0 2px 4px -2px rgb(0 0 0 / 10%)
  static const List<BoxShadow> bookCover = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.10),
      offset: Offset(0, 4),
      blurRadius: 6,
      spreadRadius: -1,
    ),
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.10),
      offset: Offset(0, 2),
      blurRadius: 4,
      spreadRadius: -2,
    ),
  ];
}
