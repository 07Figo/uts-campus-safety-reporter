import 'package:flutter/material.dart';
import 'admin/pages/admin_media_sample_page.dart';

// UI-only media preview. Kept separate from live, role-gated Web Admin.
void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: AdminMediaSamplePage(),
  ));
}
