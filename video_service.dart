import 'dart:io';
import 'dart:math';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class VideoService {
  static const double trans = 0.5; // مدة الانتقال بالثواني
  // 0 أصلي، 1 سينمائي، 2 دافئ، 3 أبيض وأسود
  static const _filters = [
    '',
    'eq=contrast=1.2:saturation=0.8',
    'colorbalance=rs=0.1:bs=-0.1:rm=0.08:bm=-0.08,eq=saturation=1.1',
    'hue=s=0',
  ];
  // زوم مختلف لكل صورة (قوة الزوم ونقطة التركيز)
  static const _amp = [0.22, 0.14, 0.28, 0.18];
  static const _fx = [0.5, 0.25, 0.75, 0.5];
  static const _fy = [0.5, 0.4, 0.5, 0.6];

  static Future<double?> _audioDuration(String p) async {
    try {
      final session = await FFprobeKit.getMediaInformation(p);
      final info = await session.getMediaInformation();
      final d = info?.getDuration();
      return d == null ? null : double.tryParse(d);
    } catch (_) {
      return null;
    }
  }

  /// يرجع مسار الفيديو أو null عند الفشل. progress من 0 إلى 1
  static Future<String?> build({
    required List<String> images,
    String? audio,
    required double secPerImage,
    String text = '',
    int filter = 0,
    int textPos = 1,
    required void Function(double) onProgress,
  }) async {
    final dir = await getTemporaryDirectory();
    final out =
        '${(await getApplicationDocumentsDirectory()).path}/ReelX_${DateTime.now().millisecondsSinceEpoch}.mp4';

    // Beat sync: لو الأغنية قصيرة نقص عدد الصور على قدها
    var imgs = List<String>.from(images);
    if (audio != null) {
      final ad = await _audioDuration(audio);
      if (ad != null) {
        final maxN = max(1, ((ad - trans) / secPerImage).floor());
        if (imgs.length > maxN) imgs = imgs.sublist(0, maxN);
      }
    }
    final n = imgs.length;
    final frames = ((secPerImage + trans) * 30).round();
    final total = n * secPerImage + trans;

    final fg = StringBuffer();
    // Ken Burns: زوم إن ثم أوت لكل صورة
    for (var i = 0; i < n; i++) {
      final a = _amp[i % 4], fx = _fx[i % 4], fy = _fy[i % 4];
      fg.write("[$i:v]scale=1350:2400:force_original_aspect_ratio=increase,crop=1350:2400,"
          "zoompan=z='1+$a*sin(PI*on/${frames - 1})':x='(iw-iw/zoom)*$fx':y='(ih-ih/zoom)*$fy'"
          ":d=$frames:s=1080x1920:fps=30,setsar=1,format=yuv420p[v$i];");
    }
    // انتقالات fade / zoomin بطول 0.5 ثانية
    var last = 'v0';
    for (var k = 1; k < n; k++) {
      final tr = k.isOdd ? 'zoomin' : 'fade';
      final off = (k * secPerImage).toStringAsFixed(2);
      fg.write('[$last][v$k]xfade=transition=$tr:duration=$trans:offset=$off[x$k];');
      last = 'x$k';
    }
    // فلتر + نص متحرك (fade in/out) في أمر واحد
    final post = <String>[];
    if (_filters[filter].isNotEmpty) post.add(_filters[filter]);
    if (text.trim().isNotEmpty) {
      final fontData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
      final font = File('${dir.path}/font.ttf')..writeAsBytesSync(fontData.buffer.asUint8List());
      final tf = File('${dir.path}/text.txt')..writeAsStringSync(text.trim());
      final y = ['h*0.12', '(h-text_h)/2', 'h*0.78'][textPos];
      final t = total.toStringAsFixed(2);
      post.add("drawtext=fontfile='${font.path}':textfile='${tf.path}':fontsize=72:fontcolor=white:"
          "shadowcolor=black:shadowx=4:shadowy=4:x=(w-text_w)/2:y=$y:"
          "alpha='if(lt(t,0.5),t/0.5,if(gt(t,$t-0.5),($t-t)/0.5,1))'");
    }
    post.add('format=yuv420p');
    fg.write('[$last]${post.join(',')}[vout]');

    final inputs = imgs.map((p) => "-i '$p'").join(' ');
    final aIn = audio != null ? "-i '$audio' " : '';
    final aOut = audio != null ? '-map $n:a -c:a aac -b:a 192k -shortest ' : '';
    final cmd = "-y $inputs $aIn-filter_complex \"$fg\" -map \"[vout]\" $aOut"
        "-c:v libx264 -preset veryfast -crf 23 -r 30 -t ${total.toStringAsFixed(2)} "
        "-movflags +faststart '$out'";

    final totalMs = total * 1000;
    final session = await FFmpegKit.executeAsync(cmd, null, null, (s) {
      onProgress((s.getTime() / totalMs).clamp(0.0, 0.99));
    });
    final rc = await session.getReturnCode();
    return ReturnCode.isSuccess(rc) ? out : null;
  }
}
