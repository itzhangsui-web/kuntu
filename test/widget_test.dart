import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:photo_editor/app.dart';
import 'package:photo_editor/models/editor_state.dart';

void main() {
  testWidgets('App renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => EditorState(),
        child: const PhotoEditorApp(),
      ),
    );
    expect(find.text('困图'), findsWidgets);
  });
}
