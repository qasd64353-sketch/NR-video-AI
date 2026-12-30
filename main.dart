import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const NRVideoAI());

class NRVideoAI extends StatelessWidget {
  const NRVideoAI({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'NR Video AI',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF24D6A0), brightness: Brightness.dark),
      scaffoldBackgroundColor: const Color(0xFF0D121A),
      useMaterial3: true,
    ),
    home: const EditorScreen(),
  );
}

class Caption {
  Caption({required this.text, required this.start, required this.end});
  String text;
  double start;
  double end;
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  VideoPlayerController? player;
  String? videoPath;
  bool busy = false;
  String status = 'ভিডিও নির্বাচন করে এডিটিং শুরু করুন';
  String language = 'বাংলা';
  String captionColor = 'White';
  double fontSize = 24;
  final textController = TextEditingController(text: 'আপনার লেখা এখানে');
  final List<Caption> captions = [
    Caption(text: 'এখানে আপনার ক্যাপশন দেখা যাবে', start: 0, end: 3),
  ];

  @override
  void dispose() {
    player?.dispose();
    textController.dispose();
    super.dispose();
  }

  Future<void> pickVideo() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.video);
    final path = picked?.files.single.path;
    if (path == null) return;
    setState(() { busy = true; status = 'ভিডিও লোড হচ্ছে...'; });
    final next = VideoPlayerController.file(File(path));
    try {
      await next.initialize();
      await next.setLooping(false);
      final old = player;
      setState(() {
        player = next;
        videoPath = path;
        busy = false;
        status = 'ভিডিও প্রস্তুত';
      });
      await old?.dispose();
    } catch (e) {
      await next.dispose();
      setState(() { busy = false; status = 'ভিডিও খোলা যায়নি: $e'; });
    }
  }

  void addCaption() {
    final value = textController.text.trim();
    if (value.isEmpty) return;
    final now = player?.value.position.inMilliseconds.toDouble() ?? 0;
    setState(() {
      captions.add(Caption(text: value, start: now / 1000, end: now / 1000 + 3));
      status = 'টেক্সট টাইমলাইনে যোগ হয়েছে';
    });
  }

  Future<void> exportVideo() async {
    if (videoPath == null) {
      setState(() => status = 'আগে ভিডিও নির্বাচন করুন');
      return;
    }
    setState(() { busy = true; status = 'ভিডিও Export হচ্ছে...'; });
    try {
      final dir = await getApplicationDocumentsDirectory();
      final output = '${dir.path}/NR_Video_AI_${DateTime.now().millisecondsSinceEpoch}.mp4';
      // Basic offline export: re-encodes/copies the selected clip.
      // Burned-in styled subtitle rendering is the next milestone.
      final command = "-y -i '${videoPath!.replaceAll("'", r"'\''")}' -c:v libx264 -preset veryfast -crf 23 -c:a aac '$output'";
      await FFmpegKit.execute(command);
      if (await File(output).exists() && await File(output).length() > 0) {
        setState(() { busy = false; status = 'Export সম্পন্ন: $output'; });
      } else {
        setState(() { busy = false; status = 'Export ব্যর্থ হয়েছে। FFmpeg লগ পরীক্ষা করতে হবে।'; });
      }
    } catch (e) {
      setState(() { busy = false; status = 'Export সমস্যা: $e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.auto_awesome, color: Color(0xFF24D6A0)),
          SizedBox(width: 10),
          Text('NR Video AI', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
        actions: [
          const Center(child: Text('OFFLINE EDITOR', style: TextStyle(fontSize: 10, letterSpacing: 1.2, color: Colors.white54))),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: desktop
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(flex: 3, child: previewPanel()),
                const SizedBox(width: 14),
                Expanded(flex: 2, child: editorPanel()),
              ])
            : ListView(children: [
                SizedBox(height: 280, child: previewPanel()),
                const SizedBox(height: 12),
                editorPanel(),
              ]),
        ),
      ),
    );
  }

  Widget previewPanel() => Container(
    decoration: BoxDecoration(color: const Color(0xFF05080D), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white12)),
    clipBehavior: Clip.antiAlias,
    child: Stack(alignment: Alignment.center, children: [
      if (player != null && player!.value.isInitialized)
        Center(child: AspectRatio(aspectRatio: player!.value.aspectRatio, child: VideoPlayer(player!)))
      else
        Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.video_library_outlined, size: 58, color: Colors.white30),
          const SizedBox(height: 10),
          const Text('ভিডিও প্রিভিউ', style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: busy ? null : pickVideo, icon: const Icon(Icons.add), label: const Text('ভিডিও যোগ করুন')),
        ]),
      if (player != null && player!.value.isInitialized)
        Positioned(bottom: 16, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .78), borderRadius: BorderRadius.circular(8)),
          child: Text(captions.isEmpty ? '' : captions.last.text,
            style: TextStyle(fontSize: fontSize.clamp(12, 32), fontWeight: FontWeight.bold,
              color: captionColor == 'Yellow' ? Colors.yellow : Colors.white)),
        )),
      if (player != null)
        Positioned(right: 8, bottom: 8, child: IconButton.filledTonal(
          onPressed: () => setState(() => player!.value.isPlaying ? player!.pause() : player!.play()),
          icon: Icon(player!.value.isPlaying ? Icons.pause : Icons.play_arrow),
        )),
    ]),
  );

  Widget editorPanel() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFF171F2A), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white10)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      const Text('EDITING STUDIO', style: TextStyle(color: Color(0xFF24D6A0), fontWeight: FontWeight.bold, letterSpacing: 1.4)),
      const SizedBox(height: 14),
      OutlinedButton.icon(onPressed: busy ? null : pickVideo, icon: const Icon(Icons.video_file), label: const Text('ভিডিও নির্বাচন করুন')),
      const SizedBox(height: 14),
      const Text('টেক্সট / ক্যাপশন'),
      const SizedBox(height: 6),
      TextField(controller: textController, decoration: const InputDecoration(hintText: 'এখানে লেখা লিখুন', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      FilledButton.tonalIcon(onPressed: addCaption, icon: const Icon(Icons.add), label: const Text('টাইমলাইনে টেক্সট যোগ করুন')),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: DropdownButtonFormField<String>(
          value: language,
          decoration: const InputDecoration(labelText: 'ভাষা'),
          items: const [DropdownMenuItem(value: 'বাংলা', child: Text('বাংলা')), DropdownMenuItem(value: 'English', child: Text('English'))],
          onChanged: (v) => setState(() => language = v ?? language),
        )),
        const SizedBox(width: 10),
        Expanded(child: DropdownButtonFormField<String>(
          value: captionColor,
          decoration: const InputDecoration(labelText: 'রং'),
          items: const [DropdownMenuItem(value: 'White', child: Text('সাদা')), DropdownMenuItem(value: 'Yellow', child: Text('হলুদ'))],
          onChanged: (v) => setState(() => captionColor = v ?? captionColor),
        )),
      ]),
      const SizedBox(height: 10),
      Text('লেখার সাইজ: ${fontSize.round()}'),
      Slider(value: fontSize, min: 14, max: 40, onChanged: (v) => setState(() => fontSize = v)),
      const Divider(color: Colors.white12, height: 24),
      const Text('টাইমলাইন', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      ...captions.asMap().entries.map((entry) => ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.subtitles, color: Color(0xFF24D6A0)),
        title: Text(entry.value.text, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${entry.value.start.toStringAsFixed(1)}s – ${entry.value.end.toStringAsFixed(1)}s'),
        trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => captions.removeAt(entry.key))),
      )),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: busy ? null : exportVideo, icon: const Icon(Icons.file_download_outlined), label: Text(busy ? 'অপেক্ষা করুন...' : 'ভিডিও Export করুন')),
      const SizedBox(height: 10),
      Text(status, style: const TextStyle(color: Colors.white60, fontSize: 11)),
      const SizedBox(height: 6),
      const Text('নোট: এই সংস্করণে সাধারণ ভিডিও Export আছে। টাইমলাইনের স্টাইল করা ক্যাপশন ভিডিওতে স্থায়ীভাবে বসানো এবং Offline AI মডেল সংযোগ পরবর্তী ইন্টিগ্রেশন ধাপ।',
        style: TextStyle(color: Colors.white38, fontSize: 10)),
    ]),
  );
}
