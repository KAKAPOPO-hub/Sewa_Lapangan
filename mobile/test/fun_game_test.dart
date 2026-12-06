import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/pages/fun_game.dart';

void main() {
  testWidgets('Fun Game displays activities and join action updates locally', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: FunGamePage()));

    expect(find.text('Mini Soccer'), findsWidgets);
    expect(find.text('Fun Game Basket'), findsOneWidget);

    await tester.tap(find.text('Ikut Kegiatan').first);
    await tester.pump();

    expect(find.text('Berhasil bergabung dengan kegiatan!'), findsOneWidget);
    expect(find.text('Sudah Bergabung'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Fun Badminton'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Fun Badminton'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Fun Futsal'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Fun Futsal'), findsOneWidget);
  });
}
