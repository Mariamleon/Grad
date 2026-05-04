import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String username;

  const ResetPasswordScreen({super.key, required this.username});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final FlutterTts tts = FlutterTts();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  final FocusNode newPasswordFocus = FocusNode();
  final FocusNode confirmPasswordFocus = FocusNode();

  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _autoNavigated = false;

  static const double _minSttConfidence = 0.20;
  static const int _maxSttRetries = 1;
  int _sttRetryCount = 0;

  bool hideNewPassword = true;
  bool hideConfirmPassword = true;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
        "Reset password page. "
            "Tap the new password field to speak your password. "
            "Then tap confirm password. "
            "Long press anywhere to stop recording. "
            "Triple tap to return to welcome page.",
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    _speech.stop();
    newPasswordFocus.dispose();
    confirmPasswordFocus.dispose();
    super.dispose();
  }

  Future<void> _listenToField(
    TextEditingController controller,
    String fieldName, {
    required bool isPasswordField,
  }) async {
    if (_isListening) return;
    _sttRetryCount = 0;
    await _startListening(controller, fieldName, isPasswordField, announce: true);
  }

  String _resolveLocaleId() {
    final locale = Localizations.localeOf(context);
    return locale.toLanguageTag();
  }

  String _applyWordSymbolMapping(String text) {
    final words = text.split(' ');
    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      if (word == 'at') {
        words[i] = '@';
      } else if (word == 'dot') {
        words[i] = '.';
      } else if (word == 'underscore') {
        words[i] = '_';
      } else if (word == 'dash' || word == 'hyphen') {
        words[i] = '-';
      } else if (word == 'plus') {
        words[i] = '+';
      } else if (word == 'space') {
        words[i] = ' ';
      }
    }
    return words.join(' ');
  }

  String _processSttText({
    required String rawText,
  }) {
    print("RAW STT -> $rawText");
    final mapped = _applyWordSymbolMapping(rawText);
    print("MAPPED TEXT -> $mapped");
    final finalText = mapped;
    print("FINAL TEXT -> $finalText");
    return finalText;
  }

  Future<void> _startListening(
    TextEditingController controller,
    String fieldName,
    bool isPasswordField, {
    required bool announce,
  }) async {
    print("Listening...");
    bool available = await _speech.initialize(
      onStatus: (status) => print("STT STATUS -> $status"),
      onError: (error) {
        print("STT ERROR -> $error");
        if (mounted) {
          setState(() => _isListening = false);
        }
      },
    );
    if (!available) {
      print("STT ERROR -> not available");
      await tts.speak("Speech recognition not available");
      return;
    }

    setState(() => _isListening = true);
    if (announce) {
      await tts.speak("$fieldName field. Speak now.");
    }

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      localeId: _resolveLocaleId(),
      partialResults: true,
      onResult: (result) async {
        final rawText = result.recognizedWords;
        if (rawText.trim().isEmpty) {
          if (result.finalResult) {
            print("STT EMPTY RESULT");
            await _retryListening(controller, fieldName, isPasswordField);
          }
          return;
        }

        if (!result.finalResult) {
          print("PARTIAL STT -> $rawText");
        }

        final processed = _processSttText(rawText: rawText);
        if (result.finalResult) {
          print("FINAL STT -> $processed");
        }

        if (!result.finalResult || processed.isNotEmpty) {
          setState(() {
            controller.text = processed;
          });
        }

        if (result.finalResult) {
          final confidence = result.confidence;
          if (confidence < _minSttConfidence) {
            print("STT ERROR -> low confidence ($confidence)");
            await _retryListening(controller, fieldName, isPasswordField);
            return;
          }
          setState(() => _isListening = false);
          _checkAutoNavigate();
        }
      },
    );
  }

  Future<void> _retryListening(
    TextEditingController controller,
    String fieldName,
    bool isPasswordField,
  ) async {
    if (_sttRetryCount >= _maxSttRetries) {
      setState(() => _isListening = false);
      return;
    }
    _sttRetryCount++;
    await _speech.stop();
    setState(() => _isListening = false);
    await Future.delayed(const Duration(milliseconds: 300));
    await _startListening(controller, fieldName, isPasswordField, announce: false);
  }

  Future<void> _stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  void _checkAutoNavigate() {
    if (_autoNavigated) return;

    if (newPasswordController.text.isNotEmpty && confirmPasswordController.text.isNotEmpty) {
      if (newPasswordController.text != confirmPasswordController.text) {
        tts.speak("Passwords do not match. Please try again.");
        return;
      }

      _autoNavigated = true;

      Future.delayed(const Duration(milliseconds: 600), () async {
        await tts.speak("Password reset successful.");
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
              (_) => false,
        );
      });
    }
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
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  Widget accessiblePasswordField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool hidePassword,
    required VoidCallback toggleHide,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        readOnly: false, // now typing is allowed
        obscureText: hidePassword,
        style: const TextStyle(color: Colors.black),
        onTap: () async {
          FocusScope.of(context).requestFocus(focusNode);
          await _listenToField(controller, label, isPasswordField: true);
        },
        validator: (value) =>
        value == null || value.isEmpty ? '${getLang(context, "please_enter")} $label' : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_isListening ? Icons.mic : Icons.mic_none, color: Colors.black),
              IconButton(
                icon: Icon(
                  hidePassword ? Icons.visibility_off : Icons.visibility,
                  color: Colors.black,
                ),
                onPressed: toggleHide,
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
              key: _formKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "reset_password"),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 40),

                  accessiblePasswordField(
                    label: getLang(context, "new_password"),
                    controller: newPasswordController,
                    focusNode: newPasswordFocus,
                    hidePassword: hideNewPassword,
                    toggleHide: () {
                      setState(() => hideNewPassword = !hideNewPassword);
                    },
                  ),
                  const SizedBox(height: 25),

                  accessiblePasswordField(
                    label: getLang(context, "confirm_password"),
                    controller: confirmPasswordController,
                    focusNode: confirmPasswordFocus,
                    hidePassword: hideConfirmPassword,
                    toggleHide: () {
                      setState(() => hideConfirmPassword = !hideConfirmPassword);
                    },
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
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          _checkAutoNavigate();
                        }
                      },
                      child: Text(
                        getLang(context, "reset_password"),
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

/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/welcome_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String username;

  const ResetPasswordScreen({super.key, required this.username});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final FlutterTts tts = FlutterTts();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController =
  TextEditingController();

  final FocusNode newPasswordFocus = FocusNode();
  final FocusNode confirmPasswordFocus = FocusNode();

  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _autoNavigated = false;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
        "Reset password page. "
            "Tap the new password field to speak your password. "
            "Then tap confirm password. "
            "Long press anywhere to stop recording. "
            "Triple tap to return to welcome page.",
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    _speech.stop();

    newPasswordFocus.dispose();
    confirmPasswordFocus.dispose();

    super.dispose();
  }

  // 🎤 Start listening (same pattern everywhere)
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

  // ✅ Auto navigation when passwords are valid
  void _checkAutoNavigate() {
    if (_autoNavigated) return;

    if (newPasswordController.text.isNotEmpty &&
        confirmPasswordController.text.isNotEmpty) {
      if (newPasswordController.text !=
          confirmPasswordController.text) {
        tts.speak("Passwords do not match. Please try again.");
        return;
      }

      _autoNavigated = true;

      Future.delayed(const Duration(milliseconds: 600), () async {
        await tts.speak("Password reset successful.");

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
              (_) => false,
        );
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
        _goToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _goToWelcome() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  // 🎙️ Voice password field
  Widget voicePasswordField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        readOnly: true,
        obscureText: true,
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
              key: _formKey,
              child: Column(
                children: [
                  Text(
                    getLang(context, "reset_password"),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 40),

                  voicePasswordField(
                    label: getLang(context, "new_password"),
                    controller: newPasswordController,
                    focusNode: newPasswordFocus,
                  ),
                  const SizedBox(height: 25),

                  voicePasswordField(
                    label: getLang(context, "confirm_password"),
                    controller: confirmPasswordController,
                    focusNode: confirmPasswordFocus,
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
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          _checkAutoNavigate();
                        }
                      },
                      child: Text(
                        getLang(context, "reset_password"),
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
