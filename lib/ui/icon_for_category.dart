import 'package:flutter/material.dart';

IconData iconForCategory(String slug) {
  switch (slug) {
    case 'diapers':
      return Icons.baby_changing_station;
    case 'clothes':
      return Icons.checkroom;
    case 'toys':
      return Icons.toys;
    case 'care':
      return Icons.medical_services;
    case 'food':
      return Icons.lunch_dining;
    default:
      return Icons.category;
  }
}
