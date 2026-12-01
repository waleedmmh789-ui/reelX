import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'preview_screen.dart';
import 'rating.dart';
import 'settings_screen.dart';
import 'video_service.dart';

const kRed = Color(0xFFFF2D55);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<String> images = [];
  String? audioPath, audioName;
  double sec = 1.5;
  int filter = 0;
  int textPos = 1;
  final textCtrl = TextEditingController();
  bool busy = false;
  double progress = 0;
  String status = '';

  Future<void> pickImages() async {
    final f = await ImagePicker().pickMultiImage();
    if (f.isNotEmpty) setState(() => images = f.map((e) => e.path).toList());
  }

  Future<void> pickAudio() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (r != null && r.files.single.path != null) {
      setState(() {
        audioPath = r.files.single.path;
        audioName = r.files.single.name;
      });
    }
  }

  Future<void> make() async {
    if (images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختار صور الأول')));
      return;
    }
    setState(() { busy = true; progress = 0; status = 'جاري عمل الفيديو...'; });
    final out = await VideoService.build(
      images: images, audio: audioPath, secPerImage: sec, text: textCtrl.text, filter: filter, textPos: textPos,
      onProgress: (p) { if (mounted) setState(() => progress = p); },
    );
    if (!mounted) return;
    if (out == null) {
      setState(() { busy = false; status = 'حصل خطأ، جرب تاني'; });
      return;
    }
    await Rating.countExport();
    setState(() { busy = false; progress = 1; status = 'تم!'; });
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PreviewScreen(path: out)));
    if (mounted) setState(() { images = []; audioPath = audioName = null; textCtrl.clear(); progress = 0; status = ''; });
  }

  Widget secondary(IconData icon, String label, VoidCallback? onTap) => SizedBox(
        width: double.infinity, height: 52,
        child: ElevatedButton.icon(
          onPressed: busy ? null : onTap,
          icon: Icon(icon, color: Colors.white),
          label: Text(label, style: const TextStyle(fontSize: 16, color: Colors.white), overflow: TextOverflow.ellipsis),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1A1A1A), elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFF333333))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('ReelX', style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
            ),
          ],
        ),
        body: ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).padding.bottom), children: [
          const Text('اعمل ريلز يكسر الدنيا 🔥', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Container(
            height: 200,
            decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(16)),
            child: images.isEmpty
                ? const Center(child: Icon(Icons.photo_library_outlined, size: 56, color: Color(0xFF333333)))
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    scrollDirection: Axis.horizontal,
                    itemCount: images.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => Stack(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(10),
                          child: Image.file(File(images[i]), width: 110, height: 184, fit: BoxFit.cover)),
                      Positioned(
                        top: 4, left: 4,
                        child: GestureDetector(
                          onTap: () => setState(() => images.removeAt(i)),
                          child: const CircleAvatar(radius: 11, backgroundColor: Color(0xFF333333),
                              child: Icon(Icons.close, size: 14, color: Colors.white)),
                        ),
                      ),
                    ]),
                  ),
          ),
          const SizedBox(height: 14),
          secondary(Icons.image, images.isEmpty ? '1. اختار صور' : '1. اختار صور (${images.length})', pickImages),
          const SizedBox(height: 10),
          secondary(Icons.music_note, audioName == null ? '2. اختار أغنية MP3' : audioName!, pickAudio),
          const SizedBox(height: 14),
          const Text('مدة كل صورة', style: TextStyle(color: Color(0xFF999999))),
          const SizedBox(height: 6),
          SegmentedButton<double>(
            segments: const [
              ButtonSegment(value: 1.0, label: Text('1 ث')),
              ButtonSegment(value: 1.5, label: Text('1.5 ث')),
              ButtonSegment(value: 2.0, label: Text('2 ث')),
              ButtonSegment(value: 3.0, label: Text('3 ث')),
            ],
            selected: {sec},
            onSelectionChanged: busy ? null : (s) => setState(() => sec = s.first),
          ),
          const SizedBox(height: 14),
          const Text('الفلتر', style: TextStyle(color: Color(0xFF999999))),
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            for (var i = 0; i < 4; i++)
              ChoiceChip(
                label: Text(['بدون فلتر', 'سينمائي', 'دافئ', 'أبيض وأسود'][i]),
                selected: filter == i,
                selectedColor: kRed,
                onSelected: busy ? null : (_) => setState(() => filter = i),
              ),
          ]),
          const SizedBox(height: 14),
          TextField(
            controller: textCtrl, enabled: !busy,
            decoration: InputDecoration(
              hintText: 'إضافة نص على الفيديو (اختياري)',
              prefixIcon: const Icon(Icons.text_fields),
              filled: true, fillColor: const Color(0xFF1A1A1A),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('نص فوق')),
              ButtonSegment(value: 1, label: Text('نص في النص')),
              ButtonSegment(value: 2, label: Text('نص تحت')),
            ],
            selected: {textPos},
            onSelectionChanged: busy ? null : (s) => setState(() => textPos = s.first),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: kRed.withOpacity(.4), blurRadius: 14, offset: const Offset(0, 4))],
              ),
              child: ElevatedButton.icon(
                onPressed: busy ? null : make,
                icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                label: const Text('اعمل الفيديو 🔥',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                    backgroundColor: kRed, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              ),
            ),
          ),
          if (busy || status.isNotEmpty) ...[
            const SizedBox(height: 16),
            if (busy) LinearProgressIndicator(value: progress, color: kRed, backgroundColor: const Color(0xFF333333)),
            const SizedBox(height: 8),
            Text(status, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF999999))),
          ],
        ]),
      );
}
