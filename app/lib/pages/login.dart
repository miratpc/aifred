import 'package:flutter/material.dart';
import 'main_scaffold.dart';
import '../api_service.dart';
import '../components/text_field.dart';
import '../components/password_field.dart';
import '../components/headers.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  LoginPageState createState() => LoginPageState();
}

class LoginPageState extends State<LoginPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isLoading = false;

  void _showLoginResult(BuildContext context, String message,
      {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(color: success ? Colors.black : Colors.white),
        ),
        backgroundColor: success ? Colors.green : Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // final storage = const FlutterSecureStorage();

  void login() async {
    setState(() => isLoading = true);
    final token = await ApiService.loginUser(
        emailController.text, passwordController.text);
    if (!mounted) return;
    setState(() => isLoading = false);

    if (token != null) {
      // await storage.write(key: 'jwt_token', value: token);

      // Decode the token or call /me to get userId
      final userId = await ApiService.getUserIdFromToken(token);
      if (!mounted) return;
      if (userId == null) {
        _showLoginResult(context, "Failed to retrieve user ID.");
        return;
      }
      // Navigator.pushReplacement(
      //   context,
      //   MaterialPageRoute(
      //     builder: (context) => MainScaffold(userId: userId),
      //   ),
      // );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => MainScaffold(userId: userId),
        ),
        (route) => false,
      );
    } else {
      _showLoginResult(context, "Login failed. Please try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Header1('Login'),
                  CustomTextField(
                    controller: emailController,
                    label: "Email",
                  ),
                  CustomPasswordField(
                    controller: passwordController,
                    label: "Password",
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: isLoading ? null : login,
                      child: const Text("Log in"),
                    ),
                  ),
                ],
              ),
            ),
            if (isLoading)
              const Positioned.fill(
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
