import 'package:aifred/api_service.dart';
import 'package:flutter/material.dart';
import 'login.dart';
import '../components/text_field.dart';
import '../components/password_field.dart';
import 'privacy_policy.dart';
import 'terms_of_service.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  SignUpPageState createState() => SignUpPageState();
}

class SignUpPageState extends State<SignUpPage> {
  final TextEditingController _userNameController = TextEditingController();
  final TextEditingController _fistNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _birthdateController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();

  String _selectedGender = 'Male';
  DateTime? _selectedDate;

  // Gender options
  final List<String> _genderOptions = ['Male', 'Female', 'Other'];

  void _showSignUpResult(BuildContext context, String message,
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

  Future<void> _selectBirthdate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      helpText: "Select your Birthdate",
      cancelText: "Cancel",
      confirmText: "Confirm",
      fieldLabelText: "Birthdate",
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _birthdateController.text = "${_selectedDate?.toLocal()}".split(' ')[0];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Sign Up', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              "Create Your Account",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            CustomTextField(controller: _userNameController, label: "Username"),
            CustomTextField(
                controller: _fistNameController, label: "First Name"),
            CustomTextField(
                controller: _lastNameController, label: "Last Name"),
            CustomTextField(controller: _emailController, label: "Email"),
            CustomPasswordField(
              controller: _passwordController,
              label: "Password",
            ),
            CustomPasswordField(
              controller: _confirmPasswordController,
              label: "Confirm Password",
            ),
            CustomTextField(
              controller: _heightController,
              label: "Height (cm)",
              // keyboardType: TextInputType.number,
            ),
            // Birthdate Picker
            GestureDetector(
              onTap: () => _selectBirthdate(context),
              child: AbsorbPointer(
                child: CustomTextField(
                  controller: _birthdateController,
                  label: "Birthdate",
                ),
              ),
            ),

            // Gender Dropdown
            DropdownButtonFormField<String>(
              value: _selectedGender,
              onChanged: (String? newValue) {
                setState(() {
                  _selectedGender = newValue!;
                });
              },
              dropdownColor: Colors.grey[900],
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: InputDecoration(
                labelText: "Gender",
                hintText: "Select your Gender",
                labelStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.grey[900],
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              items:
                  _genderOptions.map<DropdownMenuItem<String>>((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value,
                      style: const TextStyle(color: Colors.white54)),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),
            Center(
              child: Text(
                "By signing up, you agree to our Terms of Service and Privacy Policy.",
                style: TextStyle(color: Colors.grey[400]),
              ),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const PrivacyPolicyPage()),
                    );
                  },
                  child: const Text(
                    "Privacy Policy",
                    style: TextStyle(color: Colors.greenAccent),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const TermsOfServicePage()),
                    );
                  },
                  child: const Text(
                    "Terms of Service",
                    style: TextStyle(color: Colors.greenAccent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.greenAccent,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: () async {
                  // Collect user input
                  String username = _userNameController.text;
                  String firstName = _fistNameController.text;
                  String lastName = _lastNameController.text;
                  String email = _emailController.text;
                  String password = _passwordController.text;
                  String confirmPassword = _confirmPasswordController.text;
                  String height = _heightController.text;
                  String birthdate = _birthdateController.text;
                  String gender = _selectedGender;

                  // Check if any field is empty
                  if (username.isEmpty ||
                      firstName.isEmpty ||
                      lastName.isEmpty ||
                      email.isEmpty ||
                      password.isEmpty ||
                      birthdate.isEmpty ||
                      height.isEmpty ||
                      confirmPassword.isEmpty) {
                    _showSignUpResult(context,
                        "All fields are required. Please fill in the missing fields.",
                        success: false);
                    return; // Exit early without making the request
                  }
                  final heightCm = double.tryParse(height);
                  if (heightCm == null || heightCm <= 0) {
                    _showSignUpResult(
                        context, "Please enter your height in cm.",
                        success: false);
                    return;
                  }
                  // Check if password and confirm password match
                  if (password != confirmPassword) {
                    _showSignUpResult(
                        context, "Passwords do not match. Please try again.",
                        success: false);
                    return; // Exit early without making the request
                  }

                  // check if the age is above 18
                  DateTime birthDate = DateTime.parse(birthdate);
                  DateTime today = DateTime.now();
                  int age = today.year - birthDate.year;
                  if (today.month < birthDate.month ||
                      (today.month == birthDate.month &&
                          today.day < birthDate.day)) {
                    age--;
                  }
                  if (age < 18) {
                    _showSignUpResult(context,
                        "You must be at least 18 years old to sign up.",
                        success: false);
                    return; // Exit early without making the request
                  }

                  if (age > 100) {
                    _showSignUpResult(context,
                        "Please enter a valid birthdate. (You are too old for this app 😭🙏)",
                        success: false);
                    return; // Exit early without making the request
                  }

                  // Proceed with the API call if all fields are filled
                  final responseMessage = await ApiService.createUser(
                    username: username,
                    firstName: firstName,
                    lastName: lastName,
                    email: email,
                    password: password,
                    birthdate: birthdate,
                    gender: gender,
                    height: heightCm,
                  );

                  if (!context.mounted) return;
                  // Show the result (either success or failure message)
                  if (responseMessage == 'Account created successfully!') {
                    _showSignUpResult(context, responseMessage, success: true);
                  } else {
                    _showSignUpResult(context, responseMessage, success: false);
                  }
                },
                child: const Text("Sign Up",
                    style: TextStyle(color: Colors.black, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                  );
                },
                child: const Text(
                  "Already have an account? Continue to Login Page",
                  style: TextStyle(color: Colors.greenAccent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
