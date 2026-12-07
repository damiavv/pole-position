// Navigation helper: push a screen onto the current tab's stack.
import 'package:flutter/material.dart';

Future<T?> push<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));
