import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import 'core/pipeline.dart';
import 'ui/screens/library_picker_screen.dart';
import 'ui/screens/scan_screen.dart';
import 'ui/screens/cluster_review_screen.dart';
import 'ui/screens/reference_manager_screen.dart';
import 'ui/screens/sort_result_screen.dart';

class FaceSortApp extends StatelessWidget {
  const FaceSortApp({super.key});
  @override
  Widget build(BuildContext context) {
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __)=> const LibraryPickerScreen()),
      GoRoute(path: '/scan', builder: (c,s){
        final album = s.extra as AssetPathEntity;
        return ScanScreen(album: album);
      }),
      GoRoute(path: '/cluster', builder: (_,s){
        final sess = s.extra as Session;
        return ClusterReviewScreen(session: sess);
      }),
      GoRoute(path: '/references', builder: (_,s){
        final sess = s.extra as Session;
        return ReferenceManagerScreen(session: sess);
      }),
      GoRoute(path: '/sort', builder: (_,s){
        final sess = s.extra as Session;
        return SortResultScreen(session: sess);
      }),
    ]);
    return MaterialApp.router(
      title: 'FaceSort',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      routerConfig: router,
    );
  }
}
