import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/pipeline.dart';

class SelfieScreen extends StatefulWidget {
  final Session session;
  final String person;
  const SelfieScreen({super.key, required this.session, required this.person});
  @override State<SelfieScreen> createState()=> _State();
}
class _State extends State<SelfieScreen> {
  CameraController? ctrl;
  String? captured;
  @override void initState(){ super.initState(); _init(); }
  Future<void> _init() async {
    final cams = await availableCameras();
    final front = cams.firstWhere((c)=> c.lensDirection==CameraLensDirection.front, orElse: ()=> cams.first);
    ctrl = CameraController(front, ResolutionPreset.medium);
    await ctrl!.initialize();
    if(mounted) setState((){});
  }
  @override void dispose(){ ctrl?.dispose(); super.dispose(); }
  @override Widget build(BuildContext context){
    if(ctrl==null || !ctrl!.value.isInitialized) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: Text('Selfie for ${widget.person}')),
      body: Column(children:[
        Expanded(child: CameraPreview(ctrl!)),
        if(captured!=null) Image.file(File(captured!), height: 160),
        Row(children:[
          Expanded(child: FilledButton(onPressed: () async {
            final pic = await ctrl!.takePicture();
            final dir = await getTemporaryDirectory();
            final dest = '${dir.path}/selfie_${widget.person}_${DateTime.now().millisecondsSinceEpoch}.jpg';
            await File(pic.path).copy(dest);
            setState(()=> captured=dest);
          }, child: const Text('Capture'))),
          const SizedBox(width:8),
          Expanded(child: OutlinedButton(onPressed: captured==null? null: () async {
            final n = await widget.session.addReferenceFile(widget.person, captured!);
            if(!mounted) return;
            if(n==0) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No face detected, try again')));
            else Navigator.pop(context);
          }, child: const Text('Use this photo'))),
        ])
      ]),
    );
  }
}
