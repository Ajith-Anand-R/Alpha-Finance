import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/app_controller.dart';

Future<void> showCloudHostLogin(BuildContext context, WidgetRef ref) async {
  final username = TextEditingController();
  final password = TextEditingController();
  final totp = TextEditingController();
  final address = TextEditingController(text: ref.read(alphaSyncProvider).origin);
  var busy = false;
  var connected = false;
  String? error;
  await showDialog<void>(context: context, barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(builder: (ctx, update) => PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text('Connect Alpha Cloud host'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Sign in to the Alpha Cloud host to access its protected app proxy. '
            'This session grants access to the cloud host account. Use your own authorized account.'),
          TextField(controller: address, enabled: !busy, keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'Alpha Cloud HTTPS address')),
          TextField(controller: username, enabled: !busy, decoration: const InputDecoration(labelText: 'Cloud username')),
          TextField(controller: password, enabled: !busy, obscureText: true, autocorrect: false,
            decoration: const InputDecoration(labelText: 'Cloud password')),
          TextField(controller: totp, enabled: !busy, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Authenticator code (if enabled)')),
          if (error != null) Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
          if (busy) const LinearProgressIndicator(),
        ])),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: busy ? null : () async {
            update(() { busy = true; error = null; });
            try {
              final service = ref.read(alphaSyncProvider);
              await service.connectHost(username.text, password.text, totp: totp.text,
                serverOrigin: address.text);
              connected = true;
              if (ctx.mounted) Navigator.pop(ctx);
            } catch (e) {
              if (ctx.mounted) {
                update(() {
                busy = false;
                error = e is StateError ? e.message.toString() : 'Host sign-in failed. Check credentials and network.';
              });
              }
            }
          }, child: const Text('Connect')),
        ],
      ),
    )),
  );
  username.dispose(); password.dispose(); totp.dispose(); address.dispose();
  if (connected && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Alpha Cloud connected. Sign in to Finance or claim your migrated account.'),
    ));
  }
}
