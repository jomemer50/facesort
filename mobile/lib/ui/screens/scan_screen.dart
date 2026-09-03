import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../core/cache.dart';
import '../../core/pipeline.dart';
import '../../core/face_engine.dart';
import '../../services/photo_scanner.dart';
import '../../services/face_engine_mlkit_tflite.dart';
import 'package:go_router/go_router.dart';

final scanProvider = StateNotifierProvider<ScanNotifier, ScanState>((ref)=> ScanNotifier());

class ScanState {
  final bool loadingModel;
  final double progress; // 0-1
  final String status;
  final ScanResult? result;
  const ScanState({this.loadingModel=false, this.progress=0, this.status='Ready', this.result});
}

class ScanNotifier extends StateNotifier<ScanState> {
  ScanNotifier(): super(const ScanState());
  Future<void> run(AssetPathEntity album, {bool forceRescan=false}) async {
    state = const ScanState(loadingModel: true, status: 'Loading model… (first run downloads if needed)');
    FaceEngine engine;
    try { engine = await MlKitTfliteEngine.create(); } catch(e) { engine = FakeFaceEngine({}); }
    final cache = await FaceCache.openFile();
    if (forceRescan) { /* delete db rows for this album's assets could be added */ }
    final session = Session(engine: engine, cache: cache);
    final count = await album.assetCountAsync;
    final assets = await album.getAssetListRange(start: 0, end: count);
    final scanner = PhotoScanner(engine, cache);
    final result = await scanner.scan(assets, progress: (i,t,_){
      state = ScanState(progress: i/t, status: 'Scanning $i/$t');
    });
    // load faces into session
    session.faces = await cache.iterAllFaces();
    state = ScanState(progress: 1, status: 'Scanned ${result.scanned} images, ${result.faces} faces (${result.cached} cached)', result: result);
    // keep session for next screen via extra? For now stash globally (simple)
    _session = session;
  }
  Session? _session;
  Session? get session => _session;
}

class ScanScreen extends ConsumerWidget {
  final AssetPathEntity album;
  const ScanScreen({super.key, required this.album});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(scanProvider);
    return Scaffold(
      appBar: AppBar(title: Text('Scan: ${album.name}')),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        LinearProgressIndicator(value: s.progress==0? null: s.progress),
        const SizedBox(height:12),
        Text(s.status),
        const Spacer(),
        Row(children: [
          Expanded(child: FilledButton(onPressed: ()=> ref.read(scanProvider.notifier).run(album), child: const Text('Scan'))),
          const SizedBox(width:12),
          Expanded(child: OutlinedButton(onPressed: s.result==null? null: ()=> context.push('/cluster', extra: ref.read(scanProvider.notifier).session), child: const Text('Review'))),
        ])
      ])),
    );
  }
}
