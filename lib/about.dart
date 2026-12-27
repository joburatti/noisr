import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Google Play and the App Store require a link to the privacy policy in the
/// app.
final privacyPolicy = Uri.parse('https://johanburatti.se/noisr/privacy/');

/// Shows who makes the app, its privacy policy and the open-source licenses.
void showAbout(BuildContext context) => showAboutDialog(
  context: context,
  applicationName: 'noisr',
  applicationLegalese: 'Perennial Software AB',
  // As far in as the name above it
  children: const [
    Padding(padding: EdgeInsets.symmetric(horizontal: 24), child: _Privacy()),
  ],
);

class _Privacy extends StatefulWidget {
  const _Privacy();

  @override
  State<_Privacy> createState() => _PrivacyState();
}

class _PrivacyState extends State<_Privacy> {
  bool _failed = false;

  Future<void> _open() async {
    var opened = false;
    try {
      opened = await launchUrl(
        privacyPolicy,
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      // Shown like any other failure
    }
    if (mounted) setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text('noisr doesn\'t collect or share any data.'),
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: _open,
          child: const Text('Privacy policy'),
        ),
        if (_failed)
          SelectableText('Couldn\'t open a browser. Go to $privacyPolicy'),
      ],
    );
  }
}
