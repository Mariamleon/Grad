import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/widgets/custom_scaffold.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/screens/forget_password.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String username; // To know which user to reset

  const ResetPasswordScreen({super.key, required this.username});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final FlutterTts tts = FlutterTts();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 300));
      _speakInstructions();
      _startReminder();
    });
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    tts.stop();
    super.dispose();
  }

  Future<void> _speakInstructions() async {
    await tts.speak(
        "You are now in the reset password page. "
            "Enter your new password and confirm it. "
            "Triple tap to go back to the welcome page. "
            "Long press to go back to the login page."
    );
  }

  void _startReminder() {
    reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _speakInstructions();
    });
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _goToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _goToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _goToLogin() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  Widget transparentTextField({
    required String label,
    required TextEditingController controller,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return '${getLang(context, "please_enter")} $label';
          }
          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          border: InputBorder.none,
          hintText: '${getLang(context, "enter")} $label',
          hintStyle: const TextStyle(color: Colors.white54),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _goToLogin,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                   Text(
                   getLang(context, "reset_password"),
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 40),

                  transparentTextField(
                    label: getLang(context, "new_password"),
                    controller: newPasswordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  transparentTextField(
                    label: getLang(context, "confirm_password"),
                    controller: confirmPasswordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          if (newPasswordController.text !=
                              confirmPasswordController.text) {
                            ScaffoldMessenger.of(context).showSnackBar(
                               SnackBar(
                                content: Text(
                                  getLang(context, "passwords_do_not_match")
                                ),
                              ),
                            );
                            return;
                          }

                          // Later: call Firebase updatePassword()

                          ScaffoldMessenger.of(context).showSnackBar(
                             SnackBar(
                              content: Text(
                                getLang(context, "password_reset_successful")
                              ),
                            ),
                          );

                          _goToLogin();
                        }
                      },
                      child:  Text(
                        getLang(context, "reset_password"),
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//without ar-en version
/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/widgets/custom_scaffold.dart';
import 'package:viora/theme/theme.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String username; // To know which user to reset

  const ResetPasswordScreen({super.key, required this.username});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final FlutterTts tts = FlutterTts();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 300));
      _speakInstructions();
      _startReminder();
    });
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    tts.stop();
    super.dispose();
  }

  Future<void> _speakInstructions() async {
    await tts.speak(
        "You are now in the reset password page. "
            "Enter your new password and confirm it. "
            "Triple tap to go back to the welcome page. "
            "Long press to go back to the login page."
    );
  }

  void _startReminder() {
    reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _speakInstructions();
    });
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _goToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _goToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _goToLogin() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  Widget transparentTextField({
    required String label,
    required TextEditingController controller,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter $label';
          }
          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          border: InputBorder.none,
          hintText: 'Enter $label',
          hintStyle: const TextStyle(color: Colors.white54),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _goToLogin,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const Text(
                    "Reset Password",
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 40),

                  transparentTextField(
                    label: "New Password",
                    controller: newPasswordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  transparentTextField(
                    label: "Confirm Password",
                    controller: confirmPasswordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          if (newPasswordController.text !=
                              confirmPasswordController.text) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Passwords do not match."),
                              ),
                            );
                            return;
                          }

                          // Later: call Firebase updatePassword()

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Password reset successful."),
                            ),
                          );

                          _goToLogin();
                        }
                      },
                      child: const Text(
                        "Reset Password",
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
*/