import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/homePage_screen.dart';

class SignUpUser extends StatefulWidget {
  const SignUpUser({super.key});

  @override
  State<SignUpUser> createState() => _SignUpUserState();
}

class _SignUpUserState extends State<SignUpUser> {
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  final FocusNode nameFocus = FocusNode();
  final FocusNode usernameFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode motherFocus = FocusNode();
  final FocusNode cityFocus = FocusNode();

  bool _isPasswordHidden = true;
  bool _isLoading = false;

  static const String baseUrl = 'http://10.246.107.6:5000';

  @override
  void dispose() {
    nameFocus.dispose();
    usernameFocus.dispose();
    passwordFocus.dispose();
    motherFocus.dispose();
    cityFocus.dispose();
    super.dispose();
  }

  Future<void> _signupUser() async {
    if (!_formSignupKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final url = Uri.parse('$baseUrl/api/Account/signup');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "name": nameController.text.trim(),
          "email": usernameController.text.trim(),
          "password": passwordController.text.trim(),
          "motherName": motherNameController.text.trim(),
          "birthCity": birthCityController.text.trim(),
          "isHelper": 0, // Regular user
        }),
      );

      setState(() => _isLoading = false);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('accessToken', data['accessToken']);
        await prefs.setString('refreshToken', data['refreshToken']);

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
              (_) => false,
        );
      } else {
        String message = 'Signup failed';
        try {
          final data = jsonDecode(response.body);
          if (data['message'] != null) message = data['message'];
        } catch (_) {}
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection error: $e')),
      );
    }
  }

  Widget normalTextField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscure = false,
    bool isPasswordField = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.black.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        obscureText: isPasswordField ? _isPasswordHidden : obscure,
        style: const TextStyle(color: Colors.black),
        onTap: () => FocusScope.of(context).requestFocus(focusNode),
        validator: (value) =>
        value == null || value.isEmpty
            ? '${getLang(context, "please_enter")} $label'
            : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          suffixIcon: isPasswordField
              ? IconButton(
            icon: Icon(
              _isPasswordHidden ? Icons.visibility_off : Icons.visibility,
              color: Colors.black,
            ),
            onPressed: () {
              setState(() => _isPasswordHidden = !_isPasswordHidden);
            },
          )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
        child: SingleChildScrollView(
          child: Form(
            key: _formSignupKey,
            child: Column(
              children: [
                Text(
                  getLang(context, "signup_user"),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 40),

                normalTextField(
                  label: getLang(context, "name"),
                  controller: nameController,
                  focusNode: nameFocus,
                ),
                const SizedBox(height: 25),

                normalTextField(
                  label: getLang(context, "username"),
                  controller: usernameController,
                  focusNode: usernameFocus,
                ),
                const SizedBox(height: 25),

                normalTextField(
                  label: getLang(context, "password"),
                  controller: passwordController,
                  focusNode: passwordFocus,
                  obscure: true,
                  isPasswordField: true,
                ),
                const SizedBox(height: 25),

                normalTextField(
                  label: getLang(context, "mother_name"),
                  controller: motherNameController,
                  focusNode: motherFocus,
                ),
                const SizedBox(height: 25),

                normalTextField(
                  label: getLang(context, "city_birth"),
                  controller: birthCityController,
                  focusNode: cityFocus,
                ),
                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isLoading ? null : _signupUser,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                      getLang(context, "signup"),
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
    );
  }
}
//with backend+without refsresh tokens
/*import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/signup_volunteer.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  final FocusNode nameFocus = FocusNode();
  final FocusNode emailFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode motherFocus = FocusNode();
  final FocusNode cityFocus = FocusNode();

  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _autoNavigated = false;
  bool _isPasswordHidden = true;
  bool _isLoading = false;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();

  // 🔴 Change this to your real backend URL
  static const String baseUrl = 'http://192.168.1.9:5000';

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
        "Signup page. Tap a field to type or press the microphone to speak."
            " Long press anywhere to stop recording."
            " Triple tap to return to welcome page.",
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    _speech.stop();

    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    motherNameController.dispose();
    birthCityController.dispose();

    nameFocus.dispose();
    emailFocus.dispose();
    passwordFocus.dispose();
    motherFocus.dispose();
    cityFocus.dispose();

    super.dispose();
  }

  Future<void> _listenToField(
      TextEditingController controller,
      String fieldName,
      ) async {
    if (_isListening) return;

    bool available = await _speech.initialize();
    if (!available) {
      await tts.speak("Speech recognition not available");
      return;
    }

    setState(() => _isListening = true);
    await tts.speak("$fieldName field. Speak now.");

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      onResult: (result) {
        setState(() {
          controller.text = result.recognizedWords;
        });
        _checkAutoNavigate();
      },
    );
  }

  Future<void> _stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  void _checkAutoNavigate() {
    if (_autoNavigated) return;

    if (nameController.text.isNotEmpty &&
        emailController.text.isNotEmpty &&
        passwordController.text.isNotEmpty &&
        motherNameController.text.isNotEmpty &&
        birthCityController.text.isNotEmpty) {
      _autoNavigated = true;
    }
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  void _navigateToLogin() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: emailController.text,
          password: passwordController.text,
        ),
      ),
          (_) => false,
    );
  }

  void _navigateToVolunteerSignup() {
    tts.stop();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SignUpVolunteer(),
      ),
    );
  }

  Future<void> _registerUser() async {
    if (!_formSignupKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final url = Uri.parse('$baseUrl/api/Account/register');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'displayName': nameController.text.trim(),
          'email': emailController.text.trim(),
          'password': passwordController.text.trim(),
          'motherName': motherNameController.text.trim(),
          'cityOfBirth': birthCityController.text.trim(),
          'isHelper': false,
        }),
      );

      setState(() {
        _isLoading = false;
      });

      if (response.statusCode == 200) {
        await tts.speak("Sign up successful");
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('SignUp Successfully')),
        );

        _navigateToLogin();
      } else if (response.statusCode == 400) {
        String message = 'Failed to SignUp';

        try {
          final data = jsonDecode(response.body);
          if (data is Map && data['message'] != null) {
            message = data['message'].toString();
          }
        } catch (_) {}

        await tts.speak("Sign up failed");
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      } else {
        await tts.speak("Something went wrong");
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${response.statusCode}'),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      await tts.speak("Connection error");
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection error: $e')),
      );
    }
  }

  Widget voiceTextField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscure = false,
    bool isPasswordField = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        obscureText: isPasswordField ? _isPasswordHidden : obscure,
        style: const TextStyle(color: Colors.black),
        keyboardType: label.toLowerCase().contains('username')
            ? TextInputType.emailAddress
            : TextInputType.text,
        onTap: () {
          FocusScope.of(context).requestFocus(focusNode);
        },
        onChanged: (value) {
          _checkAutoNavigate();
        },
        validator: (value) {
          if (value == null || value.isEmpty) {
            return '${getLang(context, "please_enter")} $label';
          }

          if (label.toLowerCase().contains('username')) {
            final emailRegex =
            RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$');
            if (!emailRegex.hasMatch(value.trim())) {
              return 'Please enter a valid email';
            }
          }

          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isPasswordField)
                IconButton(
                  icon: Icon(
                    _isPasswordHidden
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: Colors.black,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordHidden = !_isPasswordHidden;
                    });
                  },
                ),
              IconButton(
                icon: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: Colors.black,
                ),
                onPressed: () async {
                  await _listenToField(controller, label);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _stopListening,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 40),

                  voiceTextField(
                    label: getLang(context, "name"),
                    controller: nameController,
                    focusNode: nameFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "username"),
                    controller:emailController,
                    focusNode: emailFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    focusNode: passwordFocus,
                    obscure: true,
                    isPasswordField: true,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                    focusNode: motherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                    focusNode: cityFocus,
                  ),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: _isLoading ? null : _registerUser,
                      child: _isLoading
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : Text(
                        getLang(context, "signup"),
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  TextButton(
                    onPressed: _navigateToVolunteerSignup,
                    child: const Text(
                      "Sign Up as Volunteer",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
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

/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/signup_volunteer.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  final FocusNode nameFocus = FocusNode();
  final FocusNode usernameFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode motherFocus = FocusNode();
  final FocusNode cityFocus = FocusNode();

  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _autoNavigated = false;
  bool _isPasswordHidden = true;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
          "Signup page. Tap a field to type or press the microphone to speak. "
              "For username, you can say for example Maria dot Ebeid. "
              "Long press anywhere to stop recording."
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    _speech.stop();

    nameFocus.dispose();
    usernameFocus.dispose();
    passwordFocus.dispose();
    motherFocus.dispose();
    cityFocus.dispose();

    super.dispose();
  }

  // 🔤 Username formatter
  String formatUsername(String input) {
    String text = input.toLowerCase().trim();

    text = text.replaceAll(" dot ", ".");
    text = text.replaceAll(" underscore ", "_");
    text = text.replaceAll(" dash ", "-");

    text = text.replaceAll(" ", "");
    text = text.replaceAll(RegExp(r'[^a-z0-9._-]'), '');

    return text;
  }

  // 🎤 Voice input
  Future<void> _listenToField(
      TextEditingController controller, String fieldName) async {
    if (_isListening) return;

    bool available = await _speech.initialize();
    if (!available) {
      await tts.speak("Speech recognition not available");
      return;
    }

    setState(() => _isListening = true);
    await tts.speak("$fieldName field. Speak now.");

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      onResult: (result) async {
        String spokenText = result.recognizedWords;

        // 👇 Apply username formatting
        if (fieldName.toLowerCase().contains("username")) {
          spokenText = formatUsername(spokenText);
          await tts.speak("Username recorded as $spokenText");
        }

        setState(() {
          controller.text = spokenText;

          controller.selection = TextSelection.fromPosition(
            TextPosition(offset: controller.text.length),
          );
        });

        _checkAutoNavigate();
      },
    );
  }

  // ⛔ Stop listening
  Future<void> _stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  // ✅ Auto navigation
  void _checkAutoNavigate() {
    if (_autoNavigated) return;

    if (nameController.text.isNotEmpty &&
        usernameController.text.isNotEmpty &&
        passwordController.text.isNotEmpty &&
        motherNameController.text.isNotEmpty &&
        birthCityController.text.isNotEmpty) {

      _autoNavigated = true;

      Future.delayed(const Duration(seconds: 1), () async {
        await tts.speak("All information received. Moving to login page.");
        _navigateToLogin();
      });
    }
  }

  // 👆 Triple tap → Welcome
  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  void _navigateToLogin() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
          (_) => false,
    );
  }

  void _navigateToVolunteerSignup() {
    tts.stop();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SignUpVolunteer()),
    );
  }

  Widget voiceTextField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscure = false,
    bool isPasswordField = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        obscureText: isPasswordField ? _isPasswordHidden : obscure,
        style: const TextStyle(color: Colors.black),

        onTap: () {
          FocusScope.of(context).requestFocus(focusNode);
        },

        onChanged: (value) {
          _checkAutoNavigate();
        },

        validator: (value) =>
        value == null || value.isEmpty
            ? '${getLang(context, "please_enter")} $label'
            : null,

        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,

          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isPasswordField)
                IconButton(
                  icon: Icon(
                    _isPasswordHidden
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: Colors.black,
                  ),
                  onPressed: () async {
                    setState(() {
                      _isPasswordHidden = !_isPasswordHidden;
                    });

                    await tts.speak(
                        _isPasswordHidden ? "Password hidden" : "Password visible"
                    );
                  },
                ),

              IconButton(
                icon: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: Colors.black,
                ),
                onPressed: () async {
                  await _listenToField(controller, label);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _stopListening,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 40),

                  voiceTextField(
                    label: getLang(context, "name"),
                    controller: nameController,
                    focusNode: nameFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                    focusNode: usernameFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    focusNode: passwordFocus,
                    obscure: true,
                    isPasswordField: true,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                    focusNode: motherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                    focusNode: cityFocus,
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate()) {
                          _navigateToLogin();
                        }
                      },
                      child: Text(
                        getLang(context, "signup"),
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  TextButton(
                    onPressed: _navigateToVolunteerSignup,
                    child: const Text(
                      "Sign Up as Volunteer",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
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

//without username formatting
/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/signup_volunteer.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  final FocusNode nameFocus = FocusNode();
  final FocusNode usernameFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode motherFocus = FocusNode();
  final FocusNode cityFocus = FocusNode();

  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _autoNavigated = false;
  bool _isPasswordHidden = true;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
        "Signup page. Tap a field to type or press the microphone to speak."
            "Long press anywhere to stop recording."
            "Triple tap to return to welcome page.",
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    _speech.stop();

    nameFocus.dispose();
    usernameFocus.dispose();
    passwordFocus.dispose();
    motherFocus.dispose();
    cityFocus.dispose();

    super.dispose();
  }

  // 🎤 Voice input
  Future<void> _listenToField(
      TextEditingController controller, String fieldName) async {
    if (_isListening) return;

    bool available = await _speech.initialize();
    if (!available) {
      await tts.speak("Speech recognition not available");
      return;
    }

    setState(() => _isListening = true);
    await tts.speak("$fieldName field. Speak now.");

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      onResult: (result) {
        setState(() {
          controller.text = result.recognizedWords;
        });

        _checkAutoNavigate();
      },
    );
  }

  // ⛔ Stop listening
  Future<void> _stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  // ✅ Auto navigation
  void _checkAutoNavigate() {
    if (_autoNavigated) return;

    if (nameController.text.isNotEmpty &&
        usernameController.text.isNotEmpty &&
        passwordController.text.isNotEmpty &&
        motherNameController.text.isNotEmpty &&
        birthCityController.text.isNotEmpty) {
      _autoNavigated = true;

      Future.delayed(const Duration(seconds: 1), () async {
        await tts.speak("All information received.");
        _navigateToLogin();
      });
    }
  }

  // 👆 Triple tap → Welcome
  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  void _navigateToLogin() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
          (_) => false,
    );
  }

  // ⭐ Navigate to Volunteer Signup
  void _navigateToVolunteerSignup() {
    tts.stop();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SignUpVolunteer(),
      ),
    );
  }

  Widget voiceTextField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscure = false,
    bool isPasswordField = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        obscureText: isPasswordField ? _isPasswordHidden : obscure,
        style: const TextStyle(color: Colors.black),
        onTap: () {
          FocusScope.of(context).requestFocus(focusNode);
        },
        onChanged: (value) {
          _checkAutoNavigate();
        },
        validator: (value) =>
        value == null || value.isEmpty
            ? '${getLang(context, "please_enter")} $label'
            : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isPasswordField)
                IconButton(
                  icon: Icon(
                    _isPasswordHidden
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: Colors.black,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordHidden = !_isPasswordHidden;
                    });
                  },
                ),
              IconButton(
                icon: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: Colors.black,
                ),
                onPressed: () async {
                  await _listenToField(controller, label);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _stopListening,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 40),

                  voiceTextField(
                    label: getLang(context, "name"),
                    controller: nameController,
                    focusNode: nameFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                    focusNode: usernameFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    focusNode: passwordFocus,
                    obscure: true,
                    isPasswordField: true,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                    focusNode: motherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                    focusNode: cityFocus,
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate()) {
                          _navigateToLogin();
                        }
                      },
                      child: Text(
                        getLang(context, "signup"),
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  TextButton(
                    onPressed: _navigateToVolunteerSignup,
                    child: const Text(
                      "Sign Up as Volunteer",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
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

//without volunteer
/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/signup_volunteer.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  final FocusNode usernameFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode fatherFocus = FocusNode();
  final FocusNode motherFocus = FocusNode();
  final FocusNode cityFocus = FocusNode();

  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _autoNavigated = false;
  bool _isPasswordHidden = true;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
      /*  "Signup page. Tap any field to start speaking. "
            "Long press anywhere to stop recording. "
            "Triple tap to return to welcome page.",
       */
          "Signup page. Tap a field to type or press the microphone to speak."
              "Long press anywhere to stop recording."
              "Triple tap to return to welcome page.",
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    _speech.stop();

    usernameFocus.dispose();
    passwordFocus.dispose();
    fatherFocus.dispose();
    motherFocus.dispose();
    cityFocus.dispose();

    super.dispose();
  }

  // 🎤 Voice input
  Future<void> _listenToField(
      TextEditingController controller, String fieldName) async {
    if (_isListening) return;

    bool available = await _speech.initialize();
    if (!available) {
      await tts.speak("Speech recognition not available");
      return;
    }

    setState(() => _isListening = true);
    await tts.speak("$fieldName field. Speak now.");

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      onResult: (result) {
        setState(() {
          controller.text = result.recognizedWords;
        });

        _checkAutoNavigate();
      },
    );
  }

  // ⛔ Stop listening
  Future<void> _stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  // ✅ Auto navigation (button still exists)
  void _checkAutoNavigate() {
    if (_autoNavigated) return;

    if (usernameController.text.isNotEmpty &&
        passwordController.text.isNotEmpty &&
        fatherNameController.text.isNotEmpty &&
        motherNameController.text.isNotEmpty &&
        birthCityController.text.isNotEmpty) {
      _autoNavigated = true;

      Future.delayed(const Duration(seconds: 1), () async {
        await tts.speak("All information received.");
        _navigateToLogin();
      });
    }
  }

  // 👆 Triple tap → Welcome
  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  void _navigateToLogin() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
          (_) => false,
    );
  }

  Widget voiceTextField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscure = false,
    bool isPasswordField = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        //readOnly: true,
        obscureText: isPasswordField ? _isPasswordHidden : obscure,
        style: const TextStyle(color: Colors.black),
       /* onTap: () async {
          FocusScope.of(context).requestFocus(focusNode);
          await _listenToField(controller, label);
        }
        */
        onTap: () {
          FocusScope.of(context).requestFocus(focusNode);
        },
        onChanged: (value) {
          _checkAutoNavigate();
        },
        validator: (value) =>
        value == null || value.isEmpty
            ? '${getLang(context, "please_enter")} $label'
            : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          /*suffixIcon: Icon(
            _isListening ? Icons.mic : Icons.mic_none,
            color: Colors.black,
          ),

          suffixIcon: IconButton(
            icon: Icon(
              _isListening ? Icons.mic : Icons.mic_none,
              color: Colors.black,
            ),
            onPressed: () async {
              await _listenToField(controller, label);
            },
          ),

           */
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isPasswordField)
                IconButton(
                  icon: Icon(
                    _isPasswordHidden ? Icons.visibility_off : Icons.visibility,
                    color: Colors.black,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordHidden = !_isPasswordHidden;
                    });
                  },
                ),
              IconButton(
                icon: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: Colors.black,
                ),
                onPressed: () async {
                  await _listenToField(controller, label);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _stopListening,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 40),

                  voiceTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                    focusNode: usernameFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    focusNode: passwordFocus,
                    obscure: true,
                    isPasswordField: true,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "father_name"),
                    controller: fatherNameController,
                    focusNode: fatherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                    focusNode: motherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                    focusNode: cityFocus,
                  ),

                  const SizedBox(height: 30),

                  // ✅ SIGNUP BUTTON — SAME AS LOGIN BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate()) {
                          _navigateToLogin();
                        }
                      },
                      child: Text(
                        getLang(context, "signup"),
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




/*without automatic navigation
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  final FocusNode usernameFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode fatherFocus = FocusNode();
  final FocusNode motherFocus = FocusNode();
  final FocusNode cityFocus = FocusNode();

  late stt.SpeechToText _speech;
  bool _isListening = false;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
          "Signup page. Tap any field to start speaking. "
              "Long press anywhere to stop recording. "
              "Triple tap to return to welcome page."
      );
    });
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    tts.stop();
    _speech.stop();

    usernameFocus.dispose();
    passwordFocus.dispose();
    fatherFocus.dispose();
    motherFocus.dispose();
    cityFocus.dispose();

    super.dispose();
  }

  // 🎤 Start listening automatically
  Future<void> _listenToField(
      TextEditingController controller,
      String fieldName,
      ) async {
    if (_isListening) return;

    bool available = await _speech.initialize();

    if (!available) {
      await tts.speak("Speech recognition not available");
      return;
    }

    setState(() => _isListening = true);

    await tts.speak("$fieldName field. Speak now.");

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      onResult: (result) {
        controller.text = result.recognizedWords;
      },
    );
  }

  // ⛔ Stop listening
  Future<void> _stopListening() async {
    if (!_isListening) return;

    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  void _navigateToLogin() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
          (_) => false,
    );
  }

  Widget voiceTextField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        readOnly: true, // IMPORTANT
        obscureText: obscure,
        style: const TextStyle(color: Colors.black),

        onTap: () async {
          FocusScope.of(context).requestFocus(focusNode);
          await _listenToField(controller, label);
        },

        validator: (value) =>
        value == null || value.isEmpty
            ? '${getLang(context, "please_enter")} $label'
            : null,

        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          suffixIcon: Icon(
            _isListening ? Icons.mic : Icons.mic_none,
            color: Colors.black,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _stopListening,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 40),

                  voiceTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                    focusNode: usernameFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    focusNode: passwordFocus,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "father_name"),
                    controller: fatherNameController,
                    focusNode: fatherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                    focusNode: motherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                    focusNode: cityFocus,
                  ),

                  const SizedBox(height: 30),

                  // --- Updated Signup Button to match Login ---
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate()) {
                          _navigateToLogin();
                        }
                      },
                      child: Text(
                        getLang(context, "signup"),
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


/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  final FocusNode usernameFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode fatherFocus = FocusNode();
  final FocusNode motherFocus = FocusNode();
  final FocusNode cityFocus = FocusNode();

  late stt.SpeechToText _speech;
  bool _isListening = false;

  bool agreePersonalData = true;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
          "Signup page. Tap any field to start speaking. "
              "Long press anywhere to stop recording. "
              "Triple tap to return to welcome page."
      );
    });
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    tts.stop();
    _speech.stop();

    usernameFocus.dispose();
    passwordFocus.dispose();
    fatherFocus.dispose();
    motherFocus.dispose();
    cityFocus.dispose();

    super.dispose();
  }

  // 🎤 Start listening automatically
  Future<void> _listenToField(
      TextEditingController controller,
      String fieldName,
      ) async {
    if (_isListening) return;

    bool available = await _speech.initialize();

    if (!available) {
      await tts.speak("Speech recognition not available");
      return;
    }

    setState(() => _isListening = true);

    await tts.speak("$fieldName field. Speak now.");

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      onResult: (result) {
        controller.text = result.recognizedWords;
      },
    );
  }

  // ⛔ Stop listening
  Future<void> _stopListening() async {
    if (!_isListening) return;

    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  void _navigateToLogin() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
          (_) => false,
    );
  }

  Widget voiceTextField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        readOnly: true, // IMPORTANT
        obscureText: obscure,
        style: const TextStyle(color: Colors.black),

        onTap: () async {
          FocusScope.of(context).requestFocus(focusNode);
          await _listenToField(controller, label);
        },

        validator: (value) =>
        value == null || value.isEmpty
            ? '${getLang(context, "please_enter")} $label'
            : null,

        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          suffixIcon: Icon(
            _isListening ? Icons.mic : Icons.mic_none,
            color: Colors.black,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _stopListening,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 40),

                  voiceTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                    focusNode: usernameFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    focusNode: passwordFocus,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "father_name"),
                    controller: fatherNameController,
                    focusNode: fatherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                    focusNode: motherFocus,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                    focusNode: cityFocus,
                  ),

                  const SizedBox(height: 30),

                  ElevatedButton(
                    onPressed: () {
                      if (_formSignupKey.currentState!.validate()) {
                        _navigateToLogin();
                      }
                    },
                    child: Text(getLang(context, "signup")),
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

/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/theme/theme.dart';


class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  late stt.SpeechToText _speech;
  bool _isListening = false;

  bool agreePersonalData = true;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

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
    _speech.stop();
    super.dispose();
  }

  // 🔊 TTS Instructions
  Future<void> _speakInstructions() async {
    await tts.speak(
        "You are now in the signup page. "
            "Fill in your username, password, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page. "
            "Long press to go to login page."
    );
  }

  // 🎤 Start listening
  Future<void> _listenToField(
      TextEditingController controller,
      String fieldName,
      ) async {
    bool available = await _speech.initialize();

    if (available) {
      await tts.speak("Speak your $fieldName now");
      setState(() => _isListening = true);

      _speech.listen(
        listenMode: stt.ListenMode.dictation,
        onResult: (result) {
          setState(() {
            controller.text = result.recognizedWords;
          });
        },
      );
    } else {
      await tts.speak("Speech recognition not available");
    }
  }

  // ⛔ Stop listening
  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  void _startReminder() {
    reminderTimer = Timer.periodic(
      const Duration(seconds: 30),
          (_) => _speakInstructions(),
    );
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  void _navigateToLogin() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
          (_) => false,
    );
  }

  // 🎨 TextField with Mic
  Widget transparentTextField({
    required String label,
    required TextEditingController controller,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.black),
        validator: (value) =>
        value == null || value.isEmpty
            ? '${getLang(context, "please_enter")} $label'
            : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          hintText: '${getLang(context, "enter")} $label',
          hintStyle: const TextStyle(color: Colors.black54),
          border: InputBorder.none,
          suffixIcon: GestureDetector(
            onTap: () => _listenToField(controller, label),
            onLongPress: _stopListening,
            child: Icon(
              _isListening ? Icons.mic : Icons.mic_none,
              color: Colors.black,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _navigateToLogin,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 40),

                  transparentTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                  ),
                  const SizedBox(height: 25),

                  transparentTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  transparentTextField(
                    label: getLang(context, "father_name"),
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  transparentTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  transparentTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 25),

                  Row(
                    children: [
                      Checkbox(
                        value: agreePersonalData,
                        activeColor: Colors.black,
                        onChanged: (v) => setState(() => agreePersonalData = v!),
                      ),
                      Text(getLang(context, "agree")),
                      const SizedBox(width: 4),
                      Text(
                        getLang(context, "personal"),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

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
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate() &&
                            agreePersonalData) {
                          _navigateToLogin();
                        }
                      },
                      child: Text(
                        getLang(context, "signup"),
                        style: const TextStyle(fontSize: 18, color: Colors.white),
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




/*without sst
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/theme/theme.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // NEW controllers
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  bool agreePersonalData = true;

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
        "You are now in the signup page. "
            "Fill in your username, password, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page, "
            "long press to go to login page."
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
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToLogin() {
    reminderTimer?.cancel();
    tts.stop();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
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
        border: Border.all(
            color: Colors.black.withOpacity(0.3),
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
      onLongPress: _navigateToLogin,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: TextStyle(
                      fontSize: 40,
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

                  // Password
                  transparentTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  // Father Name
                  transparentTextField(
                    label: getLang(context, "father_name"),
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother Name
                  transparentTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Birth City
                  transparentTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 25),

                  // Checkbox
                  Row(
                    children: [
                      Checkbox(
                        value: agreePersonalData,
                        onChanged: (bool? value) {
                          setState(() {
                            agreePersonalData = value!;
                          });
                        },
                        activeColor: lightColorScheme.primary,
                      ),
                      Text(
                        getLang(context, "agree"),
                        style: TextStyle(color: Colors.black),
                      ),
                      Text(
                        getLang(context, "personal"),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // Sign Up Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate() &&
                            agreePersonalData) {
                          _navigateToLogin();
                        } else if (!agreePersonalData) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                getLang(context, "agree_personal") ,
                              ),
                            ),
                          );
                        }
                      },
                      child:  Text(
                        getLang(context, "signup"),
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


//Without ar-en version
/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/widgets/custom_scaffold.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // NEW controllers
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  bool agreePersonalData = true;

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
        "You are now in the signup page. "
            "Fill in your username, password, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page, "
            "long press to go to login page."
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
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToLogin() {
    reminderTimer?.cancel();
    tts.stop();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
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
      onLongPress: _navigateToLogin,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Sign Up",
                    style: TextStyle(
                      fontSize: 40,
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

                  // Password
                  transparentTextField(
                    label: "Password",
                    controller: passwordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  // Father Name
                  transparentTextField(
                    label: "Father's Name",
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother Name
                  transparentTextField(
                    label: "Mother's Name",
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Birth City
                  transparentTextField(
                    label: "City of Birth",
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 25),

                  // Checkbox
                  Row(
                    children: [
                      Checkbox(
                        value: agreePersonalData,
                        onChanged: (bool? value) {
                          setState(() {
                            agreePersonalData = value!;
                          });
                        },
                        activeColor: lightColorScheme.primary,
                      ),
                      const Text(
                        'I agree to the processing of ',
                        style: TextStyle(color: Colors.white70),
                      ),
                      Text(
                        'Personal data',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: lightColorScheme.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // Sign Up Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate() &&
                            agreePersonalData) {
                          _navigateToLogin();
                        } else if (!agreePersonalData) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please agree to the processing of personal data',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        "Sign Up",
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







/* without additional info
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/widgets/custom_scaffold.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // NEW controllers
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  bool agreePersonalData = true;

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
        "You are now in the signup page. "
            "Fill in your username, password, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page, "
            "long press to go to login page."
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
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToLogin() {
    reminderTimer?.cancel();
    tts.stop();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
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
      onLongPress: _navigateToLogin,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Sign Up",
                    style: TextStyle(
                      fontSize: 40,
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

                  // Password
                  transparentTextField(
                    label: "Password",
                    controller: passwordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  // Father Name
                  transparentTextField(
                    label: "Father's Name",
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother Name
                  transparentTextField(
                    label: "Mother's Name",
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Birth City
                  transparentTextField(
                    label: "City of Birth",
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 25),

                  // Checkbox
                  Row(
                    children: [
                      Checkbox(
                        value: agreePersonalData,
                        onChanged: (bool? value) {
                          setState(() {
                            agreePersonalData = value!;
                          });
                        },
                        activeColor: lightColorScheme.primary,
                      ),
                      const Text(
                        'I agree to the processing of ',
                        style: TextStyle(color: Colors.white70),
                      ),
                      Text(
                        'Personal data',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: lightColorScheme.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // Sign Up Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate() &&
                            agreePersonalData) {
                          _navigateToLogin();
                        } else if (!agreePersonalData) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please agree to the processing of personal data',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        "Sign Up",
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






/*class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();
  late stt.SpeechToText _speech;
  bool _isListening = false;

  bool agreePersonalData = true;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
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
        "You are now in the signup page. "
            "Fill in your username, password, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page, "
            "long press to go to login page."
    );
  }
  Future<void> _listenToField(
      TextEditingController controller,
      String fieldName,
      ) async {
    bool available = await _speech.initialize();

    if (available) {
      await tts.speak("Speak your $fieldName now");

      setState(() => _isListening = true);

      _speech.listen(
        listenMode: stt.ListenMode.dictation,
        onResult: (result) {
          setState(() {
            controller.text = result.recognizedWords;
          });
        },
      );
    } else {
      await tts.speak("Speech recognition not available");
    }
  }
  void _stopListening() async {
    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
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
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToLogin() {
    reminderTimer?.cancel();
    tts.stop();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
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
          value == null || value.isEmpty ? '${getLang(context, "please_enter")} $label' : null,
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(color: Colors.white70),
            border: InputBorder.none,
            hintText: '${getLang(context, "enter")} $label',
            hintStyle: const TextStyle(color: Colors.white54),
            // 🎤 MICROPHONE BUTTON
            suffixIcon: GestureDetector(
              onTap: () => _listenToField(controller, label),
              onLongPress: _stopListening,
              child: Icon(
                _isListening ? Icons.mic : Icons.mic_none,
                color: Colors.white,
              ),
            ),
          ),
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _navigateToLogin,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    getLang(context, "signup"),
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Username
                  transparentTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                  ),
                  const SizedBox(height: 25),

                  // Password
                  transparentTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  // Father Name
                  transparentTextField(
                    label: getLang(context, "father_name"),
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother Name
                  transparentTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Birth City
                  transparentTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 25),

                  // Checkbox
                  Row(
                    children: [
                      Checkbox(
                        value: agreePersonalData,
                        onChanged: (bool? value) {
                          setState(() {
                            agreePersonalData = value!;
                          });
                        },
                        activeColor: lightColorScheme.primary,
                      ),
                      Text(
                        getLang(context, "agree"),
                        style: TextStyle(color: Colors.white70),
                      ),
                      Text(
                        getLang(context, "personal"),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: lightColorScheme.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // Sign Up Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate() &&
                            agreePersonalData) {
                          _navigateToLogin();
                        } else if (!agreePersonalData) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                getLang(context, "agree_personal") ,
                              ),
                            ),
                          );
                        }
                      },
                      child:  Text(
                        getLang(context, "signup"),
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
/*import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/widgets/custom_scaffold.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // NEW controllers
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  bool agreePersonalData = true;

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
        "You are now in the signup page. "
            "Fill in your username, password, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page, "
            "long press to go to login page."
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
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToLogin() {
    reminderTimer?.cancel();
    tts.stop();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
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
        value == null || value.isEmpty ? '${getLang(context, "please_enter")} $label' : null,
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
      onLongPress: _navigateToLogin,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Text(
                    getLang(context, "signup"),
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Username
                  transparentTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                  ),
                  const SizedBox(height: 25),

                  // Password
                  transparentTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  // Father Name
                  transparentTextField(
                    label: getLang(context, "father_name"),
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother Name
                  transparentTextField(
                    label: getLang(context, "mother_name"),
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Birth City
                  transparentTextField(
                    label: getLang(context, "city_birth"),
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 25),

                  // Checkbox
                  Row(
                    children: [
                      Checkbox(
                        value: agreePersonalData,
                        onChanged: (bool? value) {
                          setState(() {
                            agreePersonalData = value!;
                          });
                        },
                        activeColor: lightColorScheme.primary,
                      ),
                       Text(
                        getLang(context, "agree"),
                        style: TextStyle(color: Colors.white70),
                      ),
                      Text(
                        getLang(context, "personal"),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: lightColorScheme.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // Sign Up Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (!_formSignupKey.currentState!.validate()) return;

                        if (!agreePersonalData) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(getLang(context, "agree_personal")),
                            ),
                          );
                          return;
                        }

                        try {
                          await FirebaseAuth.instance.createUserWithEmailAndPassword(
                            email: usernameController.text.trim(),
                            password: passwordController.text.trim(),
                          );

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Account created successfully")),
                          );

                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LoginScreen(
                                username: usernameController.text,
                                password: passwordController.text,
                              ),
                            ),
                          );

                        } on FirebaseAuthException catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.message ?? "Signup failed")),
                          );
                        }
                      },

                      child:  Text(
                        getLang(context, "signup"),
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

//Without ar-en version
/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/widgets/custom_scaffold.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // NEW controllers
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  bool agreePersonalData = true;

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
        "You are now in the signup page. "
            "Fill in your username, password, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page, "
            "long press to go to login page."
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
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToLogin() {
    reminderTimer?.cancel();
    tts.stop();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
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
      onLongPress: _navigateToLogin,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Sign Up",
                    style: TextStyle(
                      fontSize: 40,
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

                  // Password
                  transparentTextField(
                    label: "Password",
                    controller: passwordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  // Father Name
                  transparentTextField(
                    label: "Father's Name",
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother Name
                  transparentTextField(
                    label: "Mother's Name",
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Birth City
                  transparentTextField(
                    label: "City of Birth",
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 25),

                  // Checkbox
                  Row(
                    children: [
                      Checkbox(
                        value: agreePersonalData,
                        onChanged: (bool? value) {
                          setState(() {
                            agreePersonalData = value!;
                          });
                        },
                        activeColor: lightColorScheme.primary,
                      ),
                      const Text(
                        'I agree to the processing of ',
                        style: TextStyle(color: Colors.white70),
                      ),
                      Text(
                        'Personal data',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: lightColorScheme.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // Sign Up Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate() &&
                            agreePersonalData) {
                          _navigateToLogin();
                        } else if (!agreePersonalData) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please agree to the processing of personal data',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        "Sign Up",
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







/* without additional info
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/widgets/custom_scaffold.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FlutterTts tts = FlutterTts();
  final _formSignupKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // NEW controllers
  final TextEditingController fatherNameController = TextEditingController();
  final TextEditingController motherNameController = TextEditingController();
  final TextEditingController birthCityController = TextEditingController();

  bool agreePersonalData = true;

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
        "You are now in the signup page. "
            "Fill in your username, password, father's name, mother's name, and city of birth. "
            "Triple tap to go back to the welcome page, "
            "long press to go to login page."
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
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToLogin() {
    reminderTimer?.cancel();
    tts.stop();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          username: usernameController.text,
          password: passwordController.text,
        ),
      ),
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
      onLongPress: _navigateToLogin,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formSignupKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Sign Up",
                    style: TextStyle(
                      fontSize: 40,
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

                  // Password
                  transparentTextField(
                    label: "Password",
                    controller: passwordController,
                    obscure: true,
                  ),
                  const SizedBox(height: 25),

                  // Father Name
                  transparentTextField(
                    label: "Father's Name",
                    controller: fatherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Mother Name
                  transparentTextField(
                    label: "Mother's Name",
                    controller: motherNameController,
                  ),
                  const SizedBox(height: 25),

                  // Birth City
                  transparentTextField(
                    label: "City of Birth",
                    controller: birthCityController,
                  ),
                  const SizedBox(height: 25),

                  // Checkbox
                  Row(
                    children: [
                      Checkbox(
                        value: agreePersonalData,
                        onChanged: (bool? value) {
                          setState(() {
                            agreePersonalData = value!;
                          });
                        },
                        activeColor: lightColorScheme.primary,
                      ),
                      const Text(
                        'I agree to the processing of ',
                        style: TextStyle(color: Colors.white70),
                      ),
                      Text(
                        'Personal data',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: lightColorScheme.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // Sign Up Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formSignupKey.currentState!.validate() &&
                            agreePersonalData) {
                          _navigateToLogin();
                        } else if (!agreePersonalData) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please agree to the processing of personal data',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        "Sign Up",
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
