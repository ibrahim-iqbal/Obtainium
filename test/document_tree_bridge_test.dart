import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtainium/providers/document_tree_bridge.dart';

void main() {
  const channel = MethodChannel('dev.imranr.obtainium/document_tree');

  testWidgets('parses the picked tree URI', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, 'pickDocumentTree');
      return 'content://com.android.externalstorage.documents/tree/primary%3ADownload';
    });
    final uri = await DocumentTreeBridge.instance.pickDocumentTree();
    expect(
      uri,
      Uri.parse(
        'content://com.android.externalstorage.documents/tree/primary%3ADownload',
      ),
    );
  });

  testWidgets('returns null when the picker is cancelled', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => null,
    );
    expect(await DocumentTreeBridge.instance.pickDocumentTree(), isNull);
  });

  testWidgets('propagates platform errors to the caller', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(code: 'NO_PICKER'),
    );
    expect(
      DocumentTreeBridge.instance.pickDocumentTree(),
      throwsA(isA<PlatformException>()),
    );
  });

  testWidgets('passes the exports to replace after writing', (tester) async {
    MethodCall? received;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      received = call;
      return 'Download/Obtainium/backup.json';
    });
    final path = await DocumentTreeBridge.instance.exportToDownloads(
      name: 'backup.json',
      mimeType: 'application/json',
      bytes: Uint8List.fromList([1, 2]),
      replace: [Uri.parse('content://media/external/downloads/7')],
    );
    expect(path, 'Download/Obtainium/backup.json');
    expect(received?.method, 'exportToDownloads');
    expect(received?.arguments['replace'], [
      'content://media/external/downloads/7',
    ]);
  });

  testWidgets('replaces nothing by default', (tester) async {
    MethodCall? received;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      received = call;
      return 'Download/Obtainium/manual.json';
    });
    await DocumentTreeBridge.instance.exportToDownloads(
      name: 'manual.json',
      mimeType: 'application/json',
      bytes: Uint8List(0),
    );
    expect(received?.arguments['replace'], isEmpty);
  });

  testWidgets('reports Downloads exports as unsupported off Android', (
    tester,
  ) async {
    expect(
      await DocumentTreeBridge.instance.downloadsExportsSupported(),
      isFalse,
    );
  });
}
