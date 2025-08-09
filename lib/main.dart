import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'dart:math' as math;

void main() {
  runApp(const PianoApp());
}

class PianoApp extends StatelessWidget {
  const PianoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '88键钢琴',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const PianoScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class PianoScreen extends StatefulWidget {
  const PianoScreen({Key? key}) : super(key: key);

  @override
  State<PianoScreen> createState() => _PianoScreenState();
}

class _PianoScreenState extends State<PianoScreen> {
  // 钢琴键的频率映射（基于A4=440Hz的标准）
  final List<PianoKey> pianoKeys = [];

  @override
  void initState() {
    super.initState();
    _generatePianoKeys();
  }

  void _generatePianoKeys() {
    // 88键钢琴从A0到C8
    // A0的MIDI编号是21，C8是108
    for (int i = 21; i <= 108; i++) {
      pianoKeys.add(PianoKey.fromMidiNote(i));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('88键钢琴 - 点击或触摸弹奏'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              '点击或触摸钢琴键来弹奏音乐',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: PianoWidget(keys: pianoKeys)),
        ],
      ),
    );
  }
}

class PianoKey {
  final int midiNote;
  final String noteName;
  final double frequency;
  final bool isBlack;
  final String baseNote;
  final int octave;

  PianoKey({
    required this.midiNote,
    required this.noteName,
    required this.frequency,
    required this.isBlack,
    required this.baseNote,
    required this.octave,
  });

  // 根据MIDI音符编号创建钢琴键
  factory PianoKey.fromMidiNote(int midiNote) {
    const double a4Frequency = 440.0;
    double frequency = a4Frequency * pow(2, (midiNote - 69) / 12);

    // 计算音符名称
    List<String> noteNames = [
      'C',
      'C#',
      'D',
      'D#',
      'E',
      'F',
      'F#',
      'G',
      'G#',
      'A',
      'A#',
      'B',
    ];
    int noteIndex = (midiNote - 12) % 12;
    int octave = (midiNote - 12) ~/ 12;

    String noteName = '${noteNames[noteIndex]}$octave';
    String baseNote = noteNames[noteIndex];
    bool isBlack = baseNote.contains('#');

    return PianoKey(
      midiNote: midiNote,
      noteName: noteName,
      frequency: frequency,
      isBlack: isBlack,
      baseNote: baseNote,
      octave: octave,
    );
  }
}

class PianoWidget extends StatefulWidget {
  final List<PianoKey> keys;

  const PianoWidget({Key? key, required this.keys}) : super(key: key);

  @override
  State<PianoWidget> createState() => _PianoWidgetState();
}

class _PianoWidgetState extends State<PianoWidget> {
  Set<int> pressedKeys = <int>{};

  // 播放音符
  void _playNote(double frequency) {
    try {
      // 使用Web Audio API播放声音
      final audioContext = web.AudioContext();
      final oscillator = audioContext.createOscillator();
      final gainNode = audioContext.createGain();

      oscillator.connect(gainNode); //.connectNode(gainNode);
      gainNode.connect(audioContext.destination);

      oscillator.frequency.value = frequency;
      oscillator.type = 'sine';

      gainNode.gain.value = 0.2;

      oscillator.start(0);

      // 0.5秒后停止
      oscillator.stop(audioContext.currentTime + 0.5);
    } catch (e) {
      // 如果Web Audio API不可用，使用系统提示音作为备选
      // 在Flutter Web中这可能不会工作，但保持代码完整性
    }
  }

  void _onKeyTap(PianoKey key) {
    setState(() {
      pressedKeys.add(key.midiNote);
    });

    _playNote(key.frequency);

    // 300ms后释放按键
    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() {
        pressedKeys.remove(key.midiNote);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 8,
      child: LayoutBuilder(
        builder: (context, constraints) {
          double containerWidth = constraints.maxWidth;
          double containerHeight = constraints.maxHeight;

          // 计算每个白键的宽度
          int whiteKeyCount = widget.keys.where((key) => !key.isBlack).length;
          double whiteKeyWidth = containerWidth / whiteKeyCount;
          double whiteKeyHeight = containerHeight * 0.8;
          double blackKeyWidth = whiteKeyWidth * 0.6;
          double blackKeyHeight = whiteKeyHeight * 0.6;

          return Container(
            width: containerWidth,
            height: containerHeight,
            color: Colors.brown[100],
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: whiteKeyCount * whiteKeyWidth,
                height: containerHeight,
                child: Stack(
                  children: [
                    // 绘制白键
                    ..._buildWhiteKeys(
                      whiteKeyWidth,
                      whiteKeyHeight,
                      blackKeyHeight,
                    ),
                    // 绘制黑键
                    ..._buildBlackKeys(
                      whiteKeyWidth,
                      whiteKeyHeight,
                      blackKeyWidth,
                      blackKeyHeight,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildWhiteKeys(
    double whiteKeyWidth,
    double whiteKeyHeight,
    double blackKeyHeight,
  ) {
    int whiteKeyIndex = 0;
    return widget.keys.where((key) => !key.isBlack).map((key) {
      int currentIndex = whiteKeyIndex;
      whiteKeyIndex++;

      return Positioned(
        left: currentIndex * whiteKeyWidth,
        child: GestureDetector(
          onTapDown: (_) => _onKeyTap(key),
          onTapUp: (_) {},
          onTapCancel: () {},
          child: Container(
            width: whiteKeyWidth,
            height: whiteKeyHeight,
            decoration: BoxDecoration(
              color: pressedKeys.contains(key.midiNote)
                  ? Colors.blue.withValues(alpha: 0.7) //withOpacity(0.7)
                  : Colors.white,
              border: Border.all(color: Colors.grey),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: Center(
              child: Text(
                key.noteName,
                style: TextStyle(
                  fontSize: whiteKeyWidth * 0.2,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildBlackKeys(
    double whiteKeyWidth,
    double whiteKeyHeight,
    double blackKeyWidth,
    double blackKeyHeight,
  ) {
    int whiteKeyIndex = 0;
    return widget.keys.asMap().entries.expand((entry) {
      int index = entry.key;
      PianoKey key = entry.value;

      if (!key.isBlack) {
        whiteKeyIndex++;
        return <Widget>[];
      }

      // 计算黑键位置
      int prevWhiteKeyIndex = whiteKeyIndex;
      double leftPosition = (prevWhiteKeyIndex - 0.3) * whiteKeyWidth;

      return [
        Positioned(
          left: leftPosition,
          top: 0,
          child: GestureDetector(
            onTapDown: (_) => _onKeyTap(key),
            onTapUp: (_) {},
            onTapCancel: () {},
            child: Container(
              width: blackKeyWidth,
              height: blackKeyHeight,
              decoration: BoxDecoration(
                color: pressedKeys.contains(key.midiNote)
                    ? Colors.purple.withValues(alpha: 0.7)
                    : Colors.black,
                border: Border.all(color: Colors.grey),
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
              child: Center(
                child: Text(
                  key.noteName,
                  style: TextStyle(
                    fontSize: blackKeyWidth * 0.25,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ];
    }).toList();
  }
}

// 简单的幂运算函数
double pow(double base, double exponent) {
  return math.pow(base, exponent).toDouble();
}
