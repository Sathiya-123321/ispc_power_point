import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/start/splash_screen.dart';
import '../features/start/home_hub_screen.dart';
import '../features/start/template_gallery_screen.dart';
import '../features/start/new_presentation_screen.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/auth/create_account_screen.dart';
import '../features/editor/editor_screen.dart';
import '../features/editor/ribbon_demo_screen.dart';
import '../features/editor/master/slide_master_screen.dart';
import '../features/editor/views/slide_sorter_view.dart';
import '../features/editor/views/notes_page_view.dart';
import '../features/present/presenter_view_screen.dart';
import '../features/present/present_mode_screen.dart';
import '../features/present/rehearse_screen.dart';
import '../features/present/live_poll_screen.dart';
import '../features/share/compare_versions_screen.dart';
import '../features/extras/brand_kit_screen.dart';
import '../features/extras/student_pack_screen.dart';
import '../features/settings/settings_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/',
      builder: (BuildContext context, GoRouterState state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/ribbon-demo',
      builder: (BuildContext context, GoRouterState state) => const RibbonDemoScreen(),
    ),
    GoRoute(
      path: '/splash',
      builder: (BuildContext context, GoRouterState state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (BuildContext context, GoRouterState state) => const HomeHubScreen(),
    ),
    GoRoute(
      path: '/template-gallery',
      builder: (BuildContext context, GoRouterState state) => const TemplateGalleryScreen(),
    ),
    GoRoute(
      path: '/new-presentation',
      builder: (BuildContext context, GoRouterState state) => const NewPresentationScreen(),
    ),
    GoRoute(
      path: '/sign-in',
      builder: (BuildContext context, GoRouterState state) => const SignInScreen(),
    ),
    GoRoute(
      path: '/create-account',
      builder: (BuildContext context, GoRouterState state) => const CreateAccountScreen(),
    ),
    GoRoute(
      path: '/editor',
      builder: (BuildContext context, GoRouterState state) => const EditorScreen(),
    ),
    GoRoute(
      path: '/slide-master',
      builder: (BuildContext context, GoRouterState state) => const SlideMasterScreen(),
    ),
    GoRoute(
      path: '/slide-sorter',
      builder: (BuildContext context, GoRouterState state) => const SlideSorterView(),
    ),
    GoRoute(
      path: '/notes-page',
      builder: (BuildContext context, GoRouterState state) => const NotesPageView(),
    ),
    GoRoute(
      path: '/presenter-view',
      builder: (BuildContext context, GoRouterState state) => const PresenterViewScreen(),
    ),
    GoRoute(
      path: '/present-mode',
      builder: (BuildContext context, GoRouterState state) => const PresentModeScreen(),
    ),
    GoRoute(
      path: '/rehearse',
      builder: (BuildContext context, GoRouterState state) => const RehearseScreen(),
    ),
    GoRoute(
      path: '/live-poll',
      builder: (BuildContext context, GoRouterState state) => const LivePollScreen(),
    ),
    GoRoute(
      path: '/compare-versions',
      builder: (BuildContext context, GoRouterState state) => const CompareVersionsScreen(),
    ),
    GoRoute(
      path: '/brand-kit',
      builder: (BuildContext context, GoRouterState state) => const BrandKitScreen(),
    ),
    GoRoute(
      path: '/student-pack',
      builder: (BuildContext context, GoRouterState state) => const StudentPackScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (BuildContext context, GoRouterState state) => const SettingsScreen(),
    ),
  ],
);
