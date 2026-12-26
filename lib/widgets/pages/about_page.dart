import 'package:alisthelper/widgets/pages/debug_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

final _body = '''
          Alist Helper is an open source app to manage alist/openlist.
      
          Free. No tracking*. No ads.

          Currently, this app is available on Windows and macOS. 
          
          Adaptation plans for more platforms are in progress, if you need faster development speed, please consider donating to me.

          *The operating system may still gather usage data.
          '''
    .splitMapJoin(
  RegExp(r'^', multiLine: true),
  onMatch: (_) => '\n',
  onNonMatch: (n) => n.trim(),
);

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            children: [
              Column(
                children: [
                  const SizedBox(height: 20),
                  Image.asset('assets/alisthelper.png',
                      height: 180, width: 180),
                  const SizedBox(height: 20),
                  Text('Alist Helper',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 20)
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '© ${DateTime.now().year} Xmarmalade',
                textAlign: TextAlign.center,
              ),
              Card(
                margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.code),
                      title: const Text('Source Code (Github)'),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: () async {
                        await launchUrl(
                            Uri.parse(
                                'https://github.com/Xmarmalade/alisthelper'),
                            mode: LaunchMode.externalApplication);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.language_rounded),
                      title: const Text('OpenList'),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: () async {
                        await launchUrl(
                            Uri.parse('https://docs.openlist.team/'));
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: const Text('License'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => LicensePage(
                                      applicationIcon: Image.asset(
                                          'assets/alisthelper.png',
                                          height: 100,
                                          width: 100),
                                    )));
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.bug_report_outlined),
                      title: const Text('Debug'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const DebugPage()));
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _body,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
