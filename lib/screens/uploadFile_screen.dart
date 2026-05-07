import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/Chat_Screen.dart';
import 'package:viora/services/document_api_service.dart';
import 'package:viora/services/tts_feedback_service.dart';

class UploadfileScreen extends StatefulWidget {
  const UploadfileScreen({super.key});

  @override
  State<UploadfileScreen> createState() => _UploadfileScreenState();
}

class _UploadfileScreenState extends State<UploadfileScreen> {
  final FlutterTts tts = FlutterTts();
  late final TtsFeedbackService _feedback;
  final DocumentApiService _documentApiService = DocumentApiService();
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _feedback = TtsFeedbackService(tts);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
        "File upload. Long press to choose your file",
      );
    });
  }

  @override
  void dispose() {
    _feedback.dispose();
    tts.stop();
    super.dispose();
  }

  /// 🔹 PICK FILE & NAVIGATE
  Future<void> pickFiles() async {
    try {
      setState(() => isLoading = true);

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
      );

      if (result != null && result.files.isNotEmpty) {
        final selectedFile = result.files.first;
        final documentName = selectedFile.name;
        final filePath = selectedFile.path;

        if (filePath == null || filePath.isEmpty) {
          throw Exception('Selected file path is empty');
        }

        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('accessToken');

        _feedback.scheduleProcessingStarted();

        final documentId = await _documentApiService.uploadDocument(
          filePath: filePath,
          authToken: token,
        );

        if (documentId == null) {
          throw Exception('Upload failed');
        }

        print('UPLOAD SUCCESS -> documentId: $documentId');

        _feedback.cancelPending();
        await _feedback.scheduleFileUploadSuccess();

        if (!mounted) return;

        print('NAVIGATION -> intent: open_document document: $documentName');

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              intent: 'open_document',
              documentName: documentName,
              documentId: documentId,
              authToken: token,
            ),
          ),
        );
      }
    } catch (e) {
      print('UPLOAD ERROR -> $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.black,
          content: Text(
            "${getLang(context, "error_pick_files")} $e",
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: pickFiles,

        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.white,
          child: Column(
            children: [

              /// 🔹 SCREEN TITLE
              Padding(
                padding: const EdgeInsets.only(top: 70, bottom: 30),
                child: Text(
                  getLang(context, "file_upload"),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),

              /// 🔹 BODY
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        isLoading
                            ? const CircularProgressIndicator(
                            color: Colors.black)
                            : SizedBox(
                          width: 180,
                          height: 45,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: pickFiles,
                            child:
                            Text(getLang(context, "upload_file")),
                          ),
                        ),

                        const SizedBox(height: 16),

                         Text(
                          getLang(context, "pick_file"),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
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

/*import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/QandA_screen.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:viora/screens/originalFile_screen.dart';
import 'package:viora/screens/summarizedFile_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UploadfileScreen extends StatefulWidget {
  const UploadfileScreen({super.key});

  @override
  State<UploadfileScreen> createState() => _UploadfileScreenState();
}

class _UploadfileScreenState extends State<UploadfileScreen> {
  final FlutterTts tts = FlutterTts();
  //List<PlatformFile> pickedFiles = [];
  bool isLoading = false;
  PlatformFile? selectedFile;
  int _currentIndex = 0;

  late final List<Widget> _pages = [
    const SizedBox.shrink(),
    OriginalFileScreen(file: null),
    const SummarizedFileScreen(),
    const QandAScreen(),
  ];

  late final List<String> _pageTitles = [
    getLang(context, "file_upload"),
    getLang(context, "original_file"),
    getLang(context, "summarized_file"),
    getLang(context, "q&a"),
  ];


  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
        "File upload. Long press to choose your file",
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    super.dispose();
  }

  /*Future<void> _speakPageInstructions() async {
    await tts.speak(getLang(context, "file_upload_page"));
  }

   */

  void pickFiles() async {
    try {
      setState(() => isLoading = true);
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'txt', 'docx'],
      );

      if (result != null && result.files.isNotEmpty) {
        selectedFile = result.files.first;
        pickedFiles = result.files;
        _pages[1] = OriginalFileScreen(file: selectedFile);
        setState(() => _currentIndex = 1);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("${getLang(context, "error_pick_files")} $e")),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  /*void openFile(PlatformFile file) {
    if (file.path != null) {
      OpenFile.open(file.path!);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("${getLang(context, "cannot_open_files")}")));
    }
  }

  String formatFileSize(int bytes) {
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(2)} KB";
    return "${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB";
  }

   */

  Widget _proNavItem({required String text, required int index}) {
    final bool isSelected = _currentIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() => _currentIndex = index);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected ? Colors.black : Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 3,
            width: isSelected ? 22 : 0,
            decoration: BoxDecoration(
              color: Colors.blueAccent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileList() {
    if (pickedFiles.isEmpty) return const SizedBox.shrink();

    return Column(
      children: pickedFiles.map((file) {
        return Card(
          child: ListTile(
            leading: const Icon(Icons.insert_drive_file),
            title: Text(file.name),
            subtitle: Text("${getLang(context, "size")}: ${(file.size / 1024).toStringAsFixed(2)} KB"),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            icon: const Icon(Icons.exit_to_app, color: Colors.white),
            onPressed: () async{
              await FirebaseAuth.instance.signOut();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false, // Remove all previous routes
              );
            },
          ),
          const SizedBox(height: 120),
          Text(
            getLang(context, _pageTitles[_currentIndex]),
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 50),
          Expanded(
            child: _currentIndex == 0
                ? SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 60.0),
                child: Column(
                  children: [
                    _buildFileList(),
                    const SizedBox(height: 150),
                    isLoading
                        ? const CircularProgressIndicator()
                        : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: pickFiles,
                        child: Text(getLang(context, "upload_file")),
                      ),
                    ),
                  ],
                ),
              ),
            )
                : _pages[_currentIndex],
          ),
          // Bottom navigation
          Container(
            height: 70,
            decoration: const BoxDecoration(
              color: Colors.blueAccent,
              boxShadow: [
                BoxShadow(
                  color: Colors.black,
                  blurRadius: 8,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _proNavItem(text: getLang(context, "upload"), index: 0),
                _proNavItem(text: getLang(context, "original"), index: 1),
                _proNavItem(text: getLang(context, "summary"), index: 2),
                _proNavItem(text: getLang(context, "q&a"), index: 3),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

 */


/*

without tts
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';


class UploadfileScreen extends StatefulWidget{
  const UploadfileScreen({super.key});

  @override
  State<UploadfileScreen> createState() => _UploadfileScreen();
}

class _UploadfileScreen extends State<UploadfileScreen>{
  List<PlatformFile> pickedFiles = [];
  bool isLoading = false;
  PlatformFile? selectedFile; // file to display content
  String? txtContent; // text content for txt files

  void pickFiles() async {
    try{
      setState(() {
        isLoading= true;
      });

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'txt', 'docx'],
      );

      if(result != null) {
        pickedFiles = result.files;
        setState(() {});
      }

      setState(() {
        isLoading= false;
      });
    }catch(e){
      print(e);
      setState(() {
        isLoading = false;
      });
    }
  }

  void openFile(PlatformFile file) {
    if (file.path != null){
      OpenFile.open(file.path!);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Cannot open this file")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SizedBox.expand(
            child: Image.asset(
              "assets/images/background.png",
               fit: BoxFit.cover,
          ),
      ),
      Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 120),
            const Text(
              "File Upload",
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 250),
            // Show uploaded files above button
            if (pickedFiles.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: pickedFiles.map((file) {
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.insert_drive_file),
                      title: Text(file.name),
                      subtitle: Text(
                          "Size: ${(file.size / 1024).toStringAsFixed(2)} KB"),
                      trailing: IconButton(
                        icon: const Icon(Icons.open_in_new),
                        onPressed: () => openFile(file),
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 20),

            // Upload button
            isLoading
                ? const CircularProgressIndicator()
                : SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: pickFiles,
                child: const Text("Upload File"),
              ),
            ),
          ],
        ),
      ),
    ],
      ),
    );
  }
}*/







