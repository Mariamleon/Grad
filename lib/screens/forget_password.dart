import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'package:viora/components/applocal.dart';
import 'package:viora/screens/reset_password.dart';
import 'package:viora/screens/welcome_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final FlutterTts tts = FlutterTts();
  final _formKey = GlobalKey<FormState>();

  late stt.SpeechToText _speech;

  final TextEditingController usernameController =
  TextEditingController();

  final TextEditingController motherNameController =
  TextEditingController();

  final TextEditingController birthCityController =
  TextEditingController();

  bool _isListening = false;
  bool _isLoading = false;

  static const String baseUrl = 'http://192.168.1.9:5000';

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
        "Forgot password page. Fill in your details or use voice input.",
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    _speech.stop();

    usernameController.dispose();
    motherNameController.dispose();
    birthCityController.dispose();

    super.dispose();
  }

  // =========================
  // 🎤 VOICE INPUT (LIKE LOGIN)
  // =========================
  Future<void> _listen(TextEditingController controller) async {
    bool available = await _speech.initialize();

    if (!available) return;

    setState(() => _isListening = true);

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      onResult: (result) {
        setState(() {
          controller.text = result.recognizedWords;
        });
      },
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() => _isListening = false);
  }

  // =========================
  // 🔐 VERIFY IDENTITY (FIXED)
  // =========================
  Future<void> _verifyIdentity() async {
    if (_isLoading) return;

    if (usernameController.text.isEmpty ||
        motherNameController.text.isEmpty ||
        birthCityController.text.isEmpty) {
      await tts.speak("Please fill all fields");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final body = {
        "email": usernameController.text.trim(),
        "motherName": motherNameController.text.trim(),
        "cityOfBirth": birthCityController.text.trim(),
      };

      final response = await http.post(
        Uri.parse('$baseUrl/api/Account/verify-account'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      setState(() => _isLoading = false);

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // ✅ FIX: backend returns token
        final String token = data['token'] ?? "";

        if (token.isEmpty) {
          await tts.speak("Verification failed: empty token");
          return;
        }

        await tts.speak("Identity verified");

        if (!mounted) return;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ResetPasswordScreen(
              username: usernameController.text.trim(),
              token: token,
            ),
          ),
        );
      } else {
        await tts.speak("Verification failed");

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data.toString())),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      await tts.speak("Connection error");
    }
  }

  // =========================
  // 🎨 UI FIELD (RESTORED STYLE)
  // =========================
  Widget field({
    required String label,
    required TextEditingController controller,
  }) {
    return GestureDetector(
      onTap: () => _listen(controller),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black26),
        ),
        child: TextFormField(
          controller: controller,
          style: const TextStyle(color: Colors.black),
          decoration: InputDecoration(
            labelText: label,
            border: InputBorder.none,
            suffixIcon: Icon(
              _isListening ? Icons.mic : Icons.mic_none,
            ),
          ),
        ),
      ),
    );
  }

  // =========================
  // UI
  // =========================
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _stopListening,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 40,
            vertical: 60,
          ),
          child: Column(
            children: [
              Text(
                getLang(context, "forgot_password"),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 40),

              field(
                label: getLang(context, "username"),
                controller: usernameController,
              ),

              const SizedBox(height: 20),

              field(
                label: getLang(context, "mother_name"),
                controller: motherNameController,
              ),

              const SizedBox(height: 20),

              field(
                label: getLang(context, "city_birth"),
                controller: birthCityController,
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed:
                  _isLoading ? null : _verifyIdentity,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                      : Text(
                    getLang(context, "verify_identity"),
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}




/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/reset_password.dart';
import 'package:viora/screens/welcome_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final FlutterTts tts = FlutterTts();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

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
        "You are now in the forgot password page. "
            "Fill in your username, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page. "
            "Long press to return to the login page."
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

  /// Speech for missing fields
  Future<void> _speakMissingFields(List<String> missing) async {
    if (missing.isEmpty) return;

    String fieldsText = missing.join(", ");
    await tts.speak(
        "You did not fill the following fields: $fieldsText. "
            "Please complete the missing fields to continue verification."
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
        border: Border.all(color: Colors.black.withOpacity(0.3),
        width: 1.5,
        ),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.black),
        validator: (value) =>
        value == null || value.isEmpty ? '${getLang(context, "please_enter")} $label' : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          hintText: '${getLang(context, "enter")} $label',
          hintStyle: const TextStyle(color: Colors.black),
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
      child: Scaffold(
          backgroundColor: Colors.white,
          body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                   Text(
                    getLang(context, "forgot_password"),
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Username
                  transparentTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                  ),
                  const SizedBox(height: 25),

                  // Father's Name
                  transparentTextField(
                    label: getLang(context, "father_name"),
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother's Name
                  transparentTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // City of Birth
                  transparentTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () async {
                        List<String> missingFields = [];

                        if (usernameController.text.isEmpty) {
                          missingFields.add(getLang(context, "username"));
                        }
                        if (fatherNameController.text.isEmpty) {
                          missingFields.add(getLang(context, "father_name"));
                        }
                        if (motherNameController.text.isEmpty) {
                          missingFields.add(getLang(context, "mother_name"));
                        }
                        if (birthCityController.text.isEmpty) {
                          missingFields.add(getLang(context, "city_birth"));
                        }

                        if (missingFields.isNotEmpty) {
                          await _speakMissingFields(missingFields);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "${getLang(context, "missing_fields")} ${missingFields.join(', ')}",
                              ),
                            ),
                          );
                          return;
                        }

                        // If all fields are filled
                        ScaffoldMessenger.of(context).showSnackBar(
                           SnackBar(
                            content: Text(
                             getLang(context, "answers_submitted"),
                            ),
                          ),
                        );

                        // Later you will navigate to ResetPasswordScreen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ResetPasswordScreen(
                              username: usernameController.text,
                            ),
                          ),
                        );
                      },
                      child:  Text(
                        getLang(context, "verify_identity"),
                        style: const TextStyle(
                            fontSize: 18,
                        color: Colors.white,
                        ),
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


/*without sound during missing data
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/widgets/custom_scaffold.dart';
import 'package:viora/theme/theme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final FlutterTts tts = FlutterTts();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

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
        "You are now in the forgot password page. "
            "Fill in your username, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page. "
            "Long press to return to the login page."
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
        validator: (value) =>
        value == null || value.isEmpty ? 'Please enter $label' : null,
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
                    "Forgot Password",
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Username
                  transparentTextField(
                    label: "Username",
                    controller: usernameController,
                  ),
                  const SizedBox(height: 25),

                  // Father's Name
                  transparentTextField(
                    label: "Father's Name",
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother's Name
                  transparentTextField(
                    label: "Mother's Name",
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // City of Birth
                  transparentTextField(
                    label: "City of Birth",
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          // later we check answers from Firebase
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Answers submitted. You will proceed to reset password.",
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        "Verify Identity",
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
}*/
