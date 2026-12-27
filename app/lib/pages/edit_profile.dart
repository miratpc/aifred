import 'package:flutter/material.dart';
import '../api_service.dart';
import '../components/text_field.dart';

class EditProfilePage extends StatefulWidget {
  final Map<String, dynamic> user;
  final int userId;

  const EditProfilePage({super.key, required this.user, required this.userId});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController usernameController;
  late TextEditingController firstNameController;
  late TextEditingController lastNameController;
  late TextEditingController emailController;
  late TextEditingController bioController;
  late TextEditingController phoneController;
  late TextEditingController specialHealthConditionsController;

  @override
  void initState() {
    super.initState();
    usernameController = TextEditingController(text: widget.user['username']);
    firstNameController =
        TextEditingController(text: widget.user['firstName'] ?? '');
    lastNameController =
        TextEditingController(text: widget.user['lastName'] ?? '');
    emailController = TextEditingController(text: widget.user['email']);
    bioController = TextEditingController(text: widget.user['bio'] ?? '');
    phoneController =
        TextEditingController(text: widget.user['phoneNumber'] ?? '');
    specialHealthConditionsController = TextEditingController(
        text: widget.user['specialHealthConditions'] ?? '');
  }

  void saveProfile() async {
    if (_formKey.currentState!.validate()) {
      final updatedData = {
        'username': usernameController.text,
        'firstName': firstNameController.text,
        'lastName': lastNameController.text,
        'email': emailController.text,
        'bio': bioController.text,
        'phoneNumber': phoneController.text,
        'specialHealthConditions': specialHealthConditionsController.text,
      };

      try {
        await ApiService.updateUser(widget.userId, updatedData);
        if (!mounted) return;
        Navigator.pop(context, true); // return true so profile page can refresh
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: const Text('Edit Profile')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                CustomTextField(
                  controller: usernameController,
                  label: 'Username',
                ),
                CustomTextField(
                  controller: firstNameController,
                  label: 'First Name',
                ),
                CustomTextField(
                  controller: lastNameController,
                  label: 'Last Name',
                ),
                CustomTextField(
                  controller: emailController,
                  label: 'Email',
                ),
                CustomTextField(
                  controller: bioController,
                  label: 'Bio',
                ),
                CustomTextField(
                  controller: phoneController,
                  label: 'Phone Number',
                ),
                CustomTextField(
                  controller: specialHealthConditionsController,
                  label: 'Special Health Conditions',
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: saveProfile,
                  child: const Text('Save Changes'),
                ),
              ],
            ),
          ),
        ));
  }
}
