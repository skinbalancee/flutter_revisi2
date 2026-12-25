import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'api.dart';

/// Menampilkan foto hasil scan, baik di Android/desktop (file) maupun web (blob URL).
Widget scanImageWidget(String path, double size) {
  // Foto riwayat ada di server dan butuh token
  if (path.startsWith('${Api.baseUrl}/')) {
    return Image.network(
      path,
      headers: {'Authorization': 'Bearer ${Api.token}'},
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          Icon(Icons.broken_image_outlined, color: Colors.black26),
    );
  }
  if (kIsWeb) {
    return Image.network(path, width: size, height: size, fit: BoxFit.cover);
  }
  return Image.file(
    File(path),
    width: size,
    height: size,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) =>
        Icon(Icons.broken_image_outlined, color: Colors.black26),
  );
}
