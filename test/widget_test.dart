import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pet_manager/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // Usamos ProviderScope porque PetManagerApp es un ConsumerStatefulWidget
    await tester.pumpWidget(const ProviderScope(child: PetManagerApp()));

    // Verificamos que al menos se renderice el widget principal
    expect(find.byType(PetManagerApp), findsOneWidget);
  });
}
