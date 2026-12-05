import 'dart:convert';

import 'package:flutter/foundation.dart';

/// The body type of a made-up response or a replaced request body.
enum DioLensSimulatedBodyType {
  /// No body.
  none,

  /// `application/json`.
  json,

  /// `text/plain`.
  text,

  /// `text/html`.
  html,

  /// `application/x-www-form-urlencoded`: text fields.
  urlEncoded,

  /// `multipart/form-data`: text and file fields.
  multipart,

  /// One raw file (an image, a PDF, a zip).
  file;

  /// The `Content-Type` sent with this body; null for [none]. Multipart gets
  /// its boundary when the body is built, and a file uses its own type.
  String? get contentType => switch (this) {
    none => null,
    json => 'application/json; charset=utf-8',
    text => 'text/plain; charset=utf-8',
    html => 'text/html; charset=utf-8',
    urlEncoded => 'application/x-www-form-urlencoded',
    multipart => 'multipart/form-data',
    file => 'application/octet-stream',
  };

  /// Whether the body is a list of form fields.
  bool get isForm => this == urlEncoded || this == multipart;

  /// Whether the body is text typed in an editor.
  bool get isText => this == json || this == text || this == html;

  /// Label in pickers, e.g. `URL-encoded form`.
  String get label => switch (this) {
    none => 'None',
    json => 'JSON',
    text => 'Text',
    html => 'HTML',
    urlEncoded => 'URL-encoded form',
    multipart => 'Multipart form',
    file => 'File',
  };
}

/// One file of a form field or a raw file body.
@immutable
class DioLensFormFile {
  /// Creates a file; [bytes] null marks a file whose content is missing (an
  /// export without files), in which case [size] keeps the original size.
  DioLensFormFile({
    required this.fileName,
    this.bytes,
    String? contentType,
    int? size,
  }) : contentType = contentType ?? guessContentType(fileName),
       size = size ?? bytes?.length ?? 0;

  /// Reads a file written by [toJson].
  factory DioLensFormFile.fromJson(Map<String, dynamic> json) {
    final encoded = json['bytes'];
    Uint8List? bytes;
    if (encoded is String && json['missing'] != true) {
      try {
        bytes = base64Decode(encoded);
      } on FormatException {
        bytes = null;
      }
    }
    return DioLensFormFile(
      fileName: json['name'] as String? ?? 'file',
      contentType: json['content_type'] as String?,
      bytes: bytes,
      size: (json['size'] as num?)?.toInt(),
    );
  }

  /// File name sent in the part's `Content-Disposition`.
  final String fileName;

  /// MIME type.
  final String contentType;

  /// The content; null when it is missing.
  final Uint8List? bytes;

  /// Size in bytes.
  final int size;

  /// Whether the content is missing and must be chosen again.
  bool get isMissing => bytes == null;

  /// A copy with the given fields replaced.
  DioLensFormFile copyWith({String? fileName, String? contentType}) =>
      DioLensFormFile(
        fileName: fileName ?? this.fileName,
        contentType: contentType ?? this.contentType,
        bytes: bytes,
        size: size,
      );

  /// JSON for storage and export; without [withBytes] the content is left
  /// out and the file is marked missing.
  Map<String, dynamic> toJson({bool withBytes = true}) => {
    'name': fileName,
    'content_type': contentType,
    'size': size,
    if (withBytes && bytes != null)
      'bytes': base64Encode(bytes!)
    else
      'missing': true,
  };

  /// A MIME type for [fileName] from its extension.
  static String guessContentType(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final ext = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
    return _types[ext] ?? 'application/octet-stream';
  }

  static const Map<String, String> _types = {
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'svg': 'image/svg+xml',
    'heic': 'image/heic',
    'pdf': 'application/pdf',
    'zip': 'application/zip',
    'json': 'application/json',
    'txt': 'text/plain',
    'csv': 'text/csv',
    'html': 'text/html',
    'xml': 'application/xml',
    'mp4': 'video/mp4',
    'mov': 'video/quicktime',
    'mp3': 'audio/mpeg',
    'wav': 'audio/wav',
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensFormFile &&
      other.fileName == fileName &&
      other.contentType == contentType &&
      other.size == size &&
      listEquals(other.bytes, bytes);

  @override
  int get hashCode => Object.hash(
    fileName,
    contentType,
    size,
    bytes == null ? null : Object.hashAll(bytes!),
  );
}

/// Whether a form field holds text or files.
enum DioLensFormFieldType {
  /// A text value.
  text,

  /// One or more files, each sent as its own part under the same key.
  file,
}

/// One row of a URL-encoded or multipart form body. Keys can repeat, and the
/// order is kept.
@immutable
class DioLensFormField {
  /// Creates a field.
  const DioLensFormField({
    required this.key,
    this.type = DioLensFormFieldType.text,
    this.value = '',
    this.files = const [],
    this.enabled = true,
    this.description = '',
  });

  /// A text field.
  const DioLensFormField.text(this.key, this.value, {this.enabled = true})
    : type = DioLensFormFieldType.text,
      files = const [],
      description = '';

  /// A file field with one file built from [bytes].
  factory DioLensFormField.file(
    String key,
    Uint8List bytes, {
    required String fileName,
    String? contentType,
  }) => DioLensFormField(
    key: key,
    type: DioLensFormFieldType.file,
    files: [
      DioLensFormFile(
        fileName: fileName,
        bytes: bytes,
        contentType: contentType,
      ),
    ],
  );

  /// A file field with several files under one key, e.g. `photos[]`.
  factory DioLensFormField.files(String key, List<DioLensFormFile> files) =>
      DioLensFormField(key: key, type: DioLensFormFieldType.file, files: files);

  /// Reads a field written by [toJson].
  factory DioLensFormField.fromJson(Map<String, dynamic> json) =>
      DioLensFormField(
        key: json['key'] as String? ?? '',
        type: json['type'] == 'file'
            ? DioLensFormFieldType.file
            : DioLensFormFieldType.text,
        value: json['value'] as String? ?? '',
        files: [
          for (final f in json['files'] as List? ?? const [])
            DioLensFormFile.fromJson((f as Map).cast<String, dynamic>()),
        ],
        enabled: json['enabled'] as bool? ?? true,
        description: json['description'] as String? ?? '',
      );

  /// Field name; may repeat.
  final String key;

  /// Text or files.
  final DioLensFormFieldType type;

  /// The value of a text field.
  final String value;

  /// The files of a file field, sent in list order.
  final List<DioLensFormFile> files;

  /// Whether the field is sent; disabled fields stay in the rule.
  final bool enabled;

  /// A note shown only in the editor.
  final String description;

  /// Whether this is a file field.
  bool get isFile => type == DioLensFormFieldType.file;

  /// Files whose content is missing.
  List<DioLensFormFile> get missingFiles => [
    for (final f in files)
      if (f.isMissing) f,
  ];

  /// A copy with the given fields replaced.
  DioLensFormField copyWith({
    String? key,
    DioLensFormFieldType? type,
    String? value,
    List<DioLensFormFile>? files,
    bool? enabled,
    String? description,
  }) => DioLensFormField(
    key: key ?? this.key,
    type: type ?? this.type,
    value: value ?? this.value,
    files: files ?? this.files,
    enabled: enabled ?? this.enabled,
    description: description ?? this.description,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson({bool withBytes = true}) => {
    'enabled': enabled,
    'key': key,
    'type': type.name,
    if (!isFile) 'value': value,
    if (isFile)
      'files': [for (final f in files) f.toJson(withBytes: withBytes)],
    if (description.isNotEmpty) 'description': description,
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensFormField &&
      other.key == key &&
      other.type == type &&
      other.value == value &&
      listEquals(other.files, files) &&
      other.enabled == enabled &&
      other.description == description;

  @override
  int get hashCode => Object.hash(
    key,
    type,
    value,
    Object.hashAll(files),
    enabled,
    description,
  );
}

/// A body made up by a rule: text, form fields or one file.
@immutable
class DioLensSimulatedBody {
  /// Creates a body.
  const DioLensSimulatedBody({
    this.type = DioLensSimulatedBodyType.json,
    this.text = '',
    this.fields = const [],
    this.file,
  });

  /// Reads a body written by [toJson].
  factory DioLensSimulatedBody.fromJson(Map<String, dynamic> json) =>
      DioLensSimulatedBody(
        type: _bodyType(json['type']),
        text: json['text'] as String? ?? '',
        fields: [
          for (final f in json['fields'] as List? ?? const [])
            DioLensFormField.fromJson((f as Map).cast<String, dynamic>()),
        ],
        file: switch (json['file']) {
          final Map<dynamic, dynamic> f => DioLensFormFile.fromJson(
            f.cast<String, dynamic>(),
          ),
          _ => null,
        },
      );

  /// What kind of body.
  final DioLensSimulatedBodyType type;

  /// Text of a JSON, text or HTML body.
  final String text;

  /// Fields of a form body.
  final List<DioLensFormField> fields;

  /// The file of a [DioLensSimulatedBodyType.file] body.
  final DioLensFormFile? file;

  /// Fields that are sent: enabled, with a key.
  List<DioLensFormField> get sentFields => [
    for (final f in fields)
      if (f.enabled && f.key.trim().isNotEmpty) f,
  ];

  /// Total size of the files sent with this body type, in bytes.
  int get fileBytes {
    if (type == DioLensSimulatedBodyType.file) return file?.size ?? 0;
    if (type != DioLensSimulatedBodyType.multipart) return 0;
    var n = 0;
    for (final f in fields) {
      if (f.isFile) {
        for (final x in f.files) {
          n += x.size;
        }
      }
    }
    return n;
  }

  /// Names of files whose content is missing.
  List<String> get missingFiles => [
    if (type == DioLensSimulatedBodyType.file && (file?.isMissing ?? false))
      file!.fileName,
    if (type == DioLensSimulatedBodyType.multipart)
      for (final f in fields)
        if (f.isFile)
          for (final x in f.missingFiles) x.fileName,
  ];

  /// A copy with the given fields replaced; [clearFile] removes [file].
  DioLensSimulatedBody copyWith({
    DioLensSimulatedBodyType? type,
    String? text,
    List<DioLensFormField>? fields,
    DioLensFormFile? file,
    bool clearFile = false,
  }) => DioLensSimulatedBody(
    type: type ?? this.type,
    text: text ?? this.text,
    fields: fields ?? this.fields,
    file: clearFile ? null : file ?? this.file,
  );

  /// This body without the parts its type doesn't use (fields of a text
  /// body, the file of a form).
  DioLensSimulatedBody get trimmed => DioLensSimulatedBody(
    type: type,
    text: type.isText ? text : '',
    fields: type.isForm ? fields : const [],
    file: type == DioLensSimulatedBodyType.file ? file : null,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson({bool withBytes = true}) => {
    'type': type.name,
    if (text.isNotEmpty) 'text': text,
    if (fields.isNotEmpty)
      'fields': [for (final f in fields) f.toJson(withBytes: withBytes)],
    if (file != null) 'file': file!.toJson(withBytes: withBytes),
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensSimulatedBody &&
      other.type == type &&
      other.text == text &&
      listEquals(other.fields, fields) &&
      other.file == file;

  @override
  int get hashCode => Object.hash(type, text, Object.hashAll(fields), file);

  static DioLensSimulatedBodyType _bodyType(Object? name) {
    for (final t in DioLensSimulatedBodyType.values) {
      if (t.name == name) return t;
    }
    return DioLensSimulatedBodyType.json;
  }
}
