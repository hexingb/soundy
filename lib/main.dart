import 'dart:io';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioRecorder _recorder = AudioRecorder();

  bool _isRecording = false;
  String? _savedAudioPath;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  Future<void> _playDemoSound() async {
    await _audioPlayer.play(AssetSource('audio/demo.mp3'));
  }

  Future<void> _onRecordDown() async {
    if (_isRecording) return;

    final tempDir = await getTemporaryDirectory();
    final filePath = p.join(
      tempDir.path,
      "record_${DateTime.now().millisecondsSinceEpoch}.m4a",
    );

    try {
      // 尝试启动录音：没有权限时，Android/iOS会在这里自动弹出系统权限弹窗
      await _recorder.start(
        RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: filePath,
      );
      setState(() {
        _isRecording = true;
        _savedAudioPath = null;
      });
    } catch (e) {
      // 用户拒绝麦克风权限 / 其他异常会进到这里
      if(mounted){
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("麦克风权限被拒绝，无法录音，请在系统设置开启权限")),
        );
      }
    }
  }

  Future<void> _onRecordUp() async {
    if (!_isRecording) return;
    final path = await _recorder.stop();
    setState(() {
      _isRecording = false;
      _savedAudioPath = path;
    });
    if (mounted && path != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("录音已保存：$path")),
      );
    }
  }

  Future<void> _playRecordedAudio() async {
    if (_savedAudioPath == null) return;
    await _audioPlayer.stop();
    await _audioPlayer.play(DeviceFileSource(_savedAudioPath!));
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _playDemoSound,
              child: const Text("播放本地asset音频"),
            ),
            const SizedBox(height: 30),

            GestureDetector(
              onLongPressStart: (_) => _onRecordDown(),
              onLongPressEnd: (_) => _onRecordUp(),
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: _isRecording ? Colors.redAccent : Colors.blueAccent,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    _isRecording ? "录音中…\n松开结束" : "长按录音",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
            if (_savedAudioPath != null)
              ElevatedButton(
                onPressed: _playRecordedAudio,
                child: const Text("播放刚刚录制的M4A"),
              )
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
