import 'package:flutter/widgets.dart';

import '../../theme/dio_lens_theme.dart';

/// The HTTP methods Dio Lens offers in filters and editors, in this order:
/// the standard ones Dio can send, plus `QUERY`.
const List<String> httpMethods = [
  'GET',
  'POST',
  'PUT',
  'PATCH',
  'DELETE',
  'QUERY',
  'HEAD',
  'OPTIONS',
];

/// Foreground and background colours of a [method] label. `HEAD` shares
/// `GET`'s, being a `GET` without a body; methods without their own colours
/// get the neutral pending ones.
(Color, Color) methodColors(DioLensTheme theme, String method) =>
    switch (method.toUpperCase()) {
      'GET' || 'HEAD' => (theme.methodGet, theme.methodGetBackground),
      'POST' => (theme.methodPost, theme.methodPostBackground),
      'PUT' => (theme.methodPut, theme.methodPutBackground),
      'PATCH' => (theme.methodPatch, theme.methodPatchBackground),
      'DELETE' => (theme.methodDelete, theme.methodDeleteBackground),
      'QUERY' => (theme.methodQuery, theme.methodQueryBackground),
      _ => (theme.pending, theme.pendingBackground),
    };
