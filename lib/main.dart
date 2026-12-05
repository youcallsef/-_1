import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MofatshApp());
}

class MofatshApp extends StatelessWidget {
  const MofatshApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'com.mofatsh.app',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueGrey,
      ),
      home: const SecretGateScreen(),
    );
  }
}

class SecretGateScreen extends StatefulWidget {
  const SecretGateScreen({super.key});

  @override
  State<SecretGateScreen> createState() => _SecretGateScreenState();
}

class _SecretGateScreenState extends State<SecretGateScreen> {
  final TextEditingController _passwordController = TextEditingController();

  // باسوورد صعب وملخبط جوه الكود (مش هقولك عليه)
  static const String _secretKey = r'Z*8!mQ4@pL9#vX2&tR7^nB5~kW3%yH6';

  static const List<String> _videoFiles = <String>[
    'One.mp4',
    'Tow.mp4',
  ];

  bool _isCopying = false;
  String _feedbackText = '';

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _requestStorageAccess() async {
    if (!Platform.isAndroid) {
      return;
    }

    final PermissionStatus storageStatus = await Permission.storage.status;
    if (!storageStatus.isGranted) {
      await Permission.storage.request();
    }
  }

  Future<Directory> _getDownloadFolder() async {
    final Directory downloadDir = Directory('/storage/emulated/0/Download');
    if (!await downloadDir.exists()) {
      await downloadDir.create(recursive: true);
    }
    return downloadDir;
  }

  Future<void> _writeVideoToDownload(String fileName, Directory targetDir) async {
    final ByteData rawAsset = await rootBundle.load('assets/$fileName');
    final Uint8List bytes = rawAsset.buffer.asUint8List(
      rawAsset.offsetInBytes,
      rawAsset.lengthInBytes,
    );

    final File outputFile = File('${targetDir.path}/$fileName');
    final IOSink writer = outputFile.openWrite(mode: FileMode.write);

    try {
      const int blockSize = 1024 * 1024; // 1 MB لكل دفعة
      for (int index = 0; index < bytes.length; index += blockSize) {
        final int endIndex =
            (index + blockSize < bytes.length) ? index + blockSize : bytes.length;
        writer.add(bytes.sublist(index, endIndex));
        await writer.flush();
      }
    } finally {
      await writer.close();
    }
  }

  Future<void> _onConfirmPressed() async {
    if (_isCopying) {
      return;
    }

    if (_passwordController.text != _secretKey) {
      setState(() {
        _feedbackText = 'الباسورد غير صحيح';
      });
      return;
    }

    setState(() {
      _isCopying = true;
      _feedbackText = 'جاري نقل الفيديوهين إلى مجلد Download...';
    });

    try {
      await _requestStorageAccess();
      final Directory downloadDir = await _getDownloadFolder();

      for (final String video in _videoFiles) {
        setState(() {
          _feedbackText = 'جاري نقل $video ...';
        });
        await _writeVideoToDownload(video, downloadDir);
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _isCopying = false;
        _feedbackText = 'تم نقل One.mp4 و Tow.mp4 إلى Download بنجاح';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isCopying = false;
        _feedbackText = 'حصل خطأ أثناء النقل: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isError =
        _feedbackText.contains('غير صحيح') || _feedbackText.contains('خطأ');

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('تسجيل الدخول'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: _passwordController,
                obscureText: true,
                enabled: !_isCopying,
                textAlign: TextAlign.center,
                onSubmitted: (_) => _onConfirmPressed(),
                decoration: InputDecoration(
                  hintText: 'اكتب الباسورد',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(50),
                    borderSide: BorderSide(color: Colors.grey.shade400),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(50),
                    borderSide: BorderSide(color: Colors.grey.shade400),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(50),
                    borderSide: const BorderSide(
                      color: Colors.blueGrey,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isCopying ? null : _onConfirmPressed,
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                  child: _isCopying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Text(
                          'تأكيد',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
              if (_feedbackText.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  _feedbackText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isError ? Colors.red.shade700 : Colors.black87,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
