import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../domain/entities/dio_lens_simulated_body.dart';

/// A [DioLensSimulatedBody] turned into bytes, with its `Content-Type`, and a
/// readable copy for captured requests.
typedef EncodedSimulatedBody = ({
  Uint8List bytes,
  String? contentType,
  Object? display,
});

/// Builds the bytes of a made-up body: text as UTF-8, forms encoded as the
/// browser would (multipart with a fresh boundary), a file as is.
Future<EncodedSimulatedBody> encodeSimulatedBody(
  DioLensSimulatedBody body,
) async {
  switch (body.type) {
    case DioLensSimulatedBodyType.none:
      return (bytes: Uint8List(0), contentType: null, display: null);
    case DioLensSimulatedBodyType.json ||
        DioLensSimulatedBodyType.text ||
        DioLensSimulatedBodyType.html:
      return (
        bytes: utf8.encode(body.text),
        contentType: body.type.contentType,
        display: body.text,
      );
    case DioLensSimulatedBodyType.urlEncoded:
      final fields = [
        for (final f in body.sentFields)
          if (!f.isFile) f,
      ];
      return (
        bytes: utf8.encode(
          fields
              .map(
                (f) =>
                    '${Uri.encodeQueryComponent(f.key)}='
                    '${Uri.encodeQueryComponent(f.value)}',
              )
              .join('&'),
        ),
        contentType: body.type.contentType,
        display: {for (final f in fields) f.key: f.value},
      );
    case DioLensSimulatedBodyType.multipart:
      final form = FormData();
      final display = <String, Object?>{};
      for (final f in body.sentFields) {
        if (!f.isFile) {
          form.fields.add(MapEntry(f.key, f.value));
          display[f.key] = f.value;
          continue;
        }
        final names = <String>[];
        for (final file in f.files) {
          final bytes = file.bytes;
          if (bytes == null) continue;
          form.files.add(
            MapEntry(
              f.key,
              MultipartFile.fromBytes(
                bytes,
                filename: file.fileName,
                contentType: DioMediaType.parse(file.contentType),
              ),
            ),
          );
          names.add(file.fileName);
        }
        display[f.key] = names.join(', ');
      }
      final bytes = await form.readAsBytes();
      return (
        bytes: bytes,
        contentType: 'multipart/form-data; boundary=${form.boundary}',
        display: display,
      );
    case DioLensSimulatedBodyType.file:
      final file = body.file;
      return (
        bytes: file?.bytes ?? Uint8List(0),
        contentType: file?.contentType ?? body.type.contentType,
        display: file == null ? null : '(${file.fileName}, ${file.size} B)',
      );
  }
}
