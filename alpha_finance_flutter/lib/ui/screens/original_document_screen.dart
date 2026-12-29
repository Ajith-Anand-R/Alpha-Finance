import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/app_database.dart';
import '../../services/vault_service.dart';

class OriginalDocumentScreen extends StatefulWidget {
  final VaultDocument document;
  const OriginalDocumentScreen({super.key, required this.document});
  @override
  State<OriginalDocumentScreen> createState() => _OriginalDocumentScreenState();
}

class _OriginalDocumentScreenState extends State<OriginalDocumentScreen> {
  static const channel = MethodChannel('com.alphafinance/statement-pdf');
  late final Future<Uint8List> bytes;
  String? pdfId;
  int pages = 0;
  String? error;

  @override
  void initState() {
    super.initState();
    bytes = VaultService.readAndDecrypt(encryptedFilePath: widget.document.encryptedFilePath,
      expectedSha256: widget.document.sha256Digest);
  }

  Future<void> openPdf(Uint8List data, [String password = '']) async {
    try {
      final opened = await channel.invokeMapMethod('open', {'bytes': data, 'password': password});
      final id = opened?['id'] as String?;
      if (!mounted) {
        if (id != null) await channel.invokeMethod('close', {'id': id});
        return;
      }
      setState(() { pdfId = id; pages = opened?['pageCount'] as int? ?? 0; error = null; });
    } on PlatformException catch (e) {
      if (!mounted) return;
      if (e.code == 'password') {
        final controller = TextEditingController();
        final password = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
          title: const Text('Document password'),
          content: TextField(controller: controller, obscureText: true),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Open')),
          ],
        ));
        controller.dispose();
        if (password != null && mounted) await openPdf(data, password);
      } else {
        setState(() => error = 'This document could not be rendered.');
      }
    }
  }

  @override
  void dispose() {
    final id = pdfId;
    if (id != null) channel.invokeMethod('close', {'id': id});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.document.title)),
    body: FutureBuilder<Uint8List>(future: bytes, builder: (context, snapshot) {
      if (snapshot.hasError) return const Center(child: Text('Could not verify and open this document.'));
      final data = snapshot.data;
      if (data == null) return const Center(child: CircularProgressIndicator());
      final name = widget.document.originalFileName.toLowerCase();
      if (name.endsWith('.pdf')) {
        if (pdfId == null) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (error != null) Text(error!),
          FilledButton(onPressed: () => openPdf(data), child: const Text('Open PDF')),
        ]));
        }
        return ListView.builder(itemCount: pages, itemBuilder: (context, index) => _PdfPage(
          key: ValueKey('$pdfId-$index'), id: pdfId!, index: index));
      }
      if (RegExp(r'\.(png|jpe?g|webp|heic|heif)$').hasMatch(name)) {
        return InteractiveViewer(maxScale: 8, child: Center(child: Image.memory(data)));
      }
      if (name.endsWith('.csv') || name.endsWith('.txt')) {
        return SingleChildScrollView(padding: const EdgeInsets.all(16),
          child: SelectableText(utf8.decode(data, allowMalformed: true)));
      }
      return const Center(child: Text('The original is retained in the vault. This format has no inline preview.'));
    }),
  );
}

class _PdfPage extends StatefulWidget {
  final String id;
  final int index;
  const _PdfPage({super.key, required this.id, required this.index});
  @override
  State<_PdfPage> createState() => _PdfPageState();
}

class _PdfPageState extends State<_PdfPage> {
  late final Future<Map<dynamic, dynamic>?> page = _OriginalDocumentScreenState.channel
      .invokeMapMethod('page', {'id': widget.id, 'index': widget.index, 'render': true});
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<dynamic, dynamic>?>(
    future: page, builder: (context, snapshot) {
      if (snapshot.hasError) return SizedBox(height: 120, child: Center(child: Text('Page ${widget.index + 1} could not be rendered.')));
      final data = snapshot.data?['image'] as Uint8List?;
      return data == null ? const SizedBox(height: 300, child: Center(child: CircularProgressIndicator()))
        : Column(children: [
          Text('Page ${widget.index + 1}'),
          InteractiveViewer(maxScale: 5, child: Image.memory(data)),
        ]);
    });
}
