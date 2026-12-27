import 'package:PiliPlus/pages/video/widgets/btr_info_panel.dart';
import 'package:PiliPlus/services/thread_ripper/network_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('BTR info refreshes in the dialog and stops when closed', (
    tester,
  ) async {
    var reads = 0;
    RipperStats? snapshot() {
      reads++;
      return (
        nodes: [(host: 'cdn.example.org', active: 2, bytesPerSecond: 1024.0)],
        active: 2,
        limit: 8,
        candidates: 4,
        successful: 1,
        bytesPerSecond: 1024.0,
        duplicateRatio: .05,
        videoBitrate: 7200000,
        ahead: reads.toDouble(),
        pieceBytes: 262144,
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: AlertDialog(
          content: SingleChildScrollView(child: BtrInfoPanel(read: snapshot)),
        ),
      ),
    );
    expect(find.text('cdn.example.org'), findsOneWidget);
    expect(find.text('7.20 Mbit/s'), findsOneWidget);
    expect(find.text('5.0%'), findsOneWidget);
    final before = reads;
    await tester.pump(const Duration(seconds: 1));
    expect(reads, greaterThan(before));
    await tester.pumpWidget(const SizedBox.shrink());
    final closed = reads;
    await tester.pump(const Duration(seconds: 2));
    expect(reads, closed);
  });
}
