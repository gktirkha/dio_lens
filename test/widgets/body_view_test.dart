import 'package:dio_lens/src/features/request_detail/presentation/widgets/body_view.dart';
import 'package:dio_lens/src/theme/dio_lens_theme_scope.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _query = 'mutation DeletePost(\$id: ID!) {\n  deletePost(id: \$id)\n}';

void main() {
  group('readableJson', () {
    test('a line break in a string starts a new line', () {
      final text = BodyView.readableJson({
        'query': _query,
        'variables': {'id': 'p11'},
      });
      expect(text, contains('"mutation DeletePost(\$id: ID!) {\n'));
      expect(text, contains('\n  deletePost(id: \$id)\n}"'));
      expect(text, isNot(contains(r'\n')));
    });

    test('\\r\\n becomes one line break', () {
      expect(BodyView.readableJson({'a': 'x\r\ny'}), contains('"x\ny"'));
    });

    test('other escapes and an escaped backslash before n stay', () {
      final text = BodyView.readableJson({'a': r'C:\new', 'b': 'say "hi"\t'});
      expect(text, contains(r'"C:\\new"'));
      expect(text, contains(r'"say \"hi\"\t"'));
    });
  });

  testWidgets('Raw shows line breaks, Copy copies encoded JSON', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await t.pumpWidget(
      const MaterialApp(
        home: DioLensThemeScope(
          child: Scaffold(
            body: SingleChildScrollView(
              child: BodyView(
                body: {'query': _query},
                contentType: 'application/json',
                emptyLabel: 'No body.',
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Raw'));
    await t.pump();
    final raw = t.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(raw, contains('{\n  deletePost'));
    expect(raw, isNot(contains(r'\n')));

    // A tap copies the encoded JSON, once the double-tap window has passed.
    await t.tap(find.text('Copy'));
    await t.pump(kDoubleTapTimeout + const Duration(milliseconds: 10));
    expect(copied, contains(r'{\n  deletePost'));
    expect(find.text('Body copied'), findsOneWidget);

    // A double tap copies it with line breaks.
    copied = null;
    await t.tap(find.text('Copy'));
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(find.text('Copy'));
    await t.pump();
    expect(copied, contains('{\n  deletePost'));
    expect(copied, isNot(contains(r'\n')));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Body with line breaks copied'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('no double tap when there is nothing to break', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: DioLensThemeScope(
          child: Scaffold(
            body: BodyView(
              body: {'id': 'p11'},
              contentType: 'application/json',
              emptyLabel: 'No body.',
            ),
          ),
        ),
      ),
    );
    expect(find.byType(Tooltip), findsNothing);
  });
}
