import 'package:flutter/material.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
      ),
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Text(
            '''This is the Privacy Policy.
We take your privacy very seriously. We do not collect personal data without your consent. By using this application, you agree to the collection and use of information in accordance with this policy.

Information Collection and Use:
We may require you to provide us with certain personally identifiable information. The information that we request will be retained and used as described in this privacy policy.

Log Data:
We want to inform you that whenever you use our Service, in case of an error in the app we collect data and information on your phone called Log Data. This Log Data may include information such as your device Internet Protocol address, device name, operating system version, app configuration, and time/date of your use.

Cookies:
Cookies are files with a small amount of data that are commonly used as anonymous unique identifiers. These are sent to your
browser from the website that you visit and are stored on your device's internal memory. This application does not use these "cookies" explicitly. However, the app may use third-party code and libraries that use "cookies" to collect information and improve their services.

Security:
We value your trust in providing us your Personal Information, thus we are striving to use commercially acceptable means of protecting it. But remember that no method of transmission over the internet or method of electronic storage is 100% secure and reliable, and we cannot guarantee its absolute security.

Changes to This Privacy Policy:
We may update our Privacy Policy from time to time. We will notify you of any changes by posting the new Privacy Policy on this page. You are advised to review this Privacy Policy periodically for any changes. Changes to this Privacy Policy are effective when they are posted on this page.

Contact Us:
If you have any questions or suggestions about our Privacy Policy, do not hesitate to contact us through the GitHub issues of this repository.
''',
            style: TextStyle(fontSize: 16),
          ),
        ),
      ),
    );
  }
}
