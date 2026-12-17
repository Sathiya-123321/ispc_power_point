import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/responsive/app_layout.dart';
import '../features/start/home_hub_screen.dart';
import '../features/start/splash_screen.dart';
import '../features/start/template_gallery_screen.dart';
import '../features/start/new_presentation_screen.dart';
import '../features/editor/editor_screen.dart';
import '../features/editor/ribbon_demo_screen.dart';
import '../features/editor/master/slide_master_screen.dart';
import '../features/editor/views/slide_sorter_view.dart';
import '../features/editor/views/notes_page_view.dart';
import '../features/present/presenter_view_screen.dart';
import '../features/present/present_mode_screen.dart';
import '../features/present/rehearse_screen.dart';
import '../features/present/live_poll_screen.dart';
import '../features/record/record_studio_screen.dart';
import '../features/share/compare_versions_screen.dart';
import '../features/extras/brand_kit_screen.dart';
import '../features/extras/student_pack_screen.dart';
import '../features/settings/settings_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: isMobilePlatform ? '/splash' : '/editor',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (BuildContext context, GoRouterState state) =>
          const SplashScreen(),
    ),
    GoRoute(
      path: '/ribbon-demo',
      builder: (BuildContext context, GoRouterState state) =>
          const RibbonDemoScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (BuildContext context, GoRouterState state) =>
          const HomeHubScreen(),
    ),
    GoRoute(
      path: '/template-gallery',
      builder: (BuildContext context, GoRouterState state) =>
          const TemplateGalleryScreen(),
    ),
    GoRoute(
      path: '/new-presentation',
      builder: (BuildContext context, GoRouterState state) =>
          const NewPresentationScreen(),
    ),
    GoRoute(
      path: '/editor',
      builder: (BuildContext context, GoRouterState state) =>
          const EditorScreen(),
    ),
    GoRoute(
      path: '/slide-master',
      builder: (BuildContext context, GoRouterState state) =>
          const SlideMasterScreen(),
    ),
    GoRoute(
      path: '/slide-sorter',
      builder: (BuildContext context, GoRouterState state) =>
          const SlideSorterView(),
    ),
    GoRoute(
      path: '/notes-page',
      builder: (BuildContext context, GoRouterState state) =>
          const NotesPageView(),
    ),
    GoRoute(
      path: '/presenter-view',
      builder: (BuildContext context, GoRouterState state) =>
          const PresenterViewScreen(),
    ),
    GoRoute(
      path: '/present-mode',
      builder: (BuildContext context, GoRouterState state) {
        final customParam = state.uri.queryParameters['custom'];
        final custom = customParam == null || customParam.isEmpty
            ? null
            : customParam
                  .split(',')
                  .map((e) => int.tryParse(e.trim()))
                  .whereType<int>()
                  .toList();
        return PresentModeScreen(
          initialSlideIndex:
              int.tryParse(state.uri.queryParameters['slide'] ?? '0') ?? 0,
          customSlideIndices: custom,
        );
      },
    ),
    GoRoute(
      path: '/rehearse',
      builder: (BuildContext context, GoRouterState state) => RehearseScreen(
        initialSlideIndex:
            int.tryParse(state.uri.queryParameters['slide'] ?? '0') ?? 0,
        recordMode: state.uri.queryParameters['record'] == '1',
      ),
    ),
    GoRoute(
      path: '/record-studio',
      builder: (BuildContext context, GoRouterState state) =>
          RecordStudioScreen(
            initialSlideIndex:
                int.tryParse(state.uri.queryParameters['slide'] ?? '0') ?? 0,
            autoStart: state.uri.queryParameters['autostart'] == '1',
            fromBeginning: state.uri.queryParameters['beginning'] == '1',
          ),
    ),
    GoRoute(
      path: '/live-poll',
      builder: (BuildContext context, GoRouterState state) =>
          const LivePollScreen(),
    ),
    GoRoute(
      path: '/compare-versions',
      builder: (BuildContext context, GoRouterState state) =>
          const CompareVersionsScreen(),
    ),
    GoRoute(
      path: '/brand-kit',
      builder: (BuildContext context, GoRouterState state) =>
          const BrandKitScreen(),
    ),
    GoRoute(
      path: '/student-pack',
      builder: (BuildContext context, GoRouterState state) =>
          const StudentPackScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (BuildContext context, GoRouterState state) =>
          const SettingsScreen(),
    ),
  ],
);
