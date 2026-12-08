/// Kinds of text in a highlighted GraphQL document.
enum GraphQLTokenKind {
  /// `query`, `mutation`, `fragment`, `on`, `true`, directives.
  keyword,

  /// The operation or fragment name.
  name,

  /// `$variables`.
  variable,

  /// Type names after `:` or `on`.
  type,

  /// String values.
  string,

  /// Comments, punctuation and the spread `...`.
  punctuation,

  /// Field names, arguments and everything else.
  plain,
}

/// Formats and highlights GraphQL documents without a parser.
abstract final class GraphQLDocument {
  static final _formatToken = RegExp(
    r'"(?:[^"\\]|\\.)*"|\.\.\.|[$@]?[A-Za-z_]\w*|-?\d+(?:\.\d+)?|[{}()\[\]:!=,|&]',
  );

  /// Re-indents a one-line document (a GET `?query=`, a hand-written string)
  /// two spaces per level; a document that already has line breaks is kept
  /// as sent.
  static String format(String document) {
    final doc = document.trim();
    if (doc.isEmpty || doc.contains('\n')) return doc;
    final out = StringBuffer();
    var text = '';
    var indent = 0, paren = 0;
    var prev = '';
    bool word(String t) => RegExp(r'^[$@\w"-]').hasMatch(t);
    String trimEnd(String s, [String chars = ' ']) {
      var end = s.length;
      while (end > 0 && chars.contains(s[end - 1])) {
        end--;
      }
      return s.substring(0, end);
    }

    void newline() => text = '${trimEnd(text)}\n${'  ' * indent}';

    for (final m in _formatToken.allMatches(doc)) {
      final t = m[0]!;
      if (paren > 0) {
        if (t == '(') paren++;
        if (t == ')') paren--;
        if (t == ':' || t == ',') {
          text += '$t ';
        } else if (t == ')' || t == ']') {
          text = trimEnd(text, ' ,') + t;
        } else {
          final space = word(t) && (word(prev) || prev == ']' || prev == '!');
          text += '${space ? ' ' : ''}$t';
        }
      } else if (t == '{') {
        text = '${trimEnd(text)} {';
        indent++;
        newline();
      } else if (t == '}') {
        indent = indent > 0 ? indent - 1 : 0;
        newline();
        text += '}';
      } else if (t == '(') {
        text = '${trimEnd(text)}(';
        paren = 1;
      } else if (t == ':') {
        text += ': ';
      } else if (indent == 0) {
        final sep = prev == '}'
            ? '\n\n'
            : (text.isNotEmpty && !RegExp(r'[\s(]$').hasMatch(text) ? ' ' : '');
        text += '$sep$t';
      } else if (prev == ':' ||
          prev == '...' ||
          t.startsWith('@') ||
          prev == 'on') {
        text += '${text.endsWith(' ') ? '' : ' '}$t';
      } else if (prev == '{') {
        text += t;
      } else {
        newline();
        text += t;
      }
      prev = t;
    }
    out.write(text.trimLeft());
    return out.toString();
  }

  static final _highlightToken = RegExp(
    r'(#[^\n]*)|("""[\s\S]*?"""|"(?:[^"\\\n]|\\.)*")|(\.\.\.)|(\$[A-Za-z_]\w*)'
    r'|(@[A-Za-z_]\w*)|([A-Za-z_]\w*)|([{}()\[\]:!=,|&]+)',
  );

  static final _keyword = RegExp(
    r'^(query|mutation|subscription|fragment|on|true|false|null)$',
  );

  /// Splits [document] into runs of text and their kind, covering every
  /// character, so the runs joined give the document back.
  static List<(String, GraphQLTokenKind)> highlight(String document) {
    final runs = <(String, GraphQLTokenKind)>[];
    void add(String text, GraphQLTokenKind kind) {
      if (text.isEmpty) return;
      if (runs.isNotEmpty && runs.last.$2 == kind) {
        runs[runs.length - 1] = (runs.last.$1 + text, kind);
      } else {
        runs.add((text, kind));
      }
    }

    var next = ''; // name, type, or type? (after a colon: capitalised only)
    var last = 0;
    for (final m in _highlightToken.allMatches(document)) {
      add(document.substring(last, m.start), GraphQLTokenKind.plain);
      last = m.end;
      final t = m[0]!;
      if (m[1] != null || m[3] != null) {
        add(t, GraphQLTokenKind.punctuation);
      } else if (m[2] != null) {
        add(t, GraphQLTokenKind.string);
      } else if (m[7] != null) {
        if (t.contains(':')) {
          next = 'type?';
        } else if (next == 'type?') {
          next = '';
        }
        add(t, GraphQLTokenKind.punctuation);
      } else if (m[4] != null) {
        add(t, GraphQLTokenKind.variable);
      } else if (m[5] != null) {
        add(t, GraphQLTokenKind.keyword);
      } else if (_keyword.hasMatch(t)) {
        add(t, GraphQLTokenKind.keyword);
        next = switch (t) {
          'query' || 'mutation' || 'subscription' || 'fragment' => 'name',
          'on' => 'type',
          _ => '',
        };
      } else if (next == 'name') {
        add(t, GraphQLTokenKind.name);
        next = '';
      } else if (next == 'type' ||
          (next == 'type?' && RegExp('^[A-Z]').hasMatch(t))) {
        add(t, GraphQLTokenKind.type);
        next = '';
      } else {
        add(t, GraphQLTokenKind.plain);
        next = '';
      }
    }
    add(document.substring(last), GraphQLTokenKind.plain);
    return runs;
  }
}
