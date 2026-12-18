import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'providers/quiz_providers.dart';

/// The in-app route a quiz QR link — or the link of a service
/// someone shared or sent — stands
/// for, or null for any other link.
///
/// The QR codes point at the web version, so they work for anyone with a
/// camera. On a phone with the app installed, Android hands the same link to
/// the app instead (see the `https` intent filter in the manifest and
/// `/.well-known/assetlinks.json` on davmanz99.github.io). The web build
/// routes after the `#`, so that is where the route is.
String? quizRouteFromLink(Uri link) {
  final web = Uri.parse(quizWebAppUrl);
  if (link.host != web.host || !link.path.startsWith(web.path.replaceAll(RegExp(r'/$'), ''))) {
    return null;
  }
  final route = link.fragment;
  const prefixes = ['/unirse', '/compartido/', '/recibir/', '/nota/'];
  if (!prefixes.any(route.startsWith)) return null;
  return route;
}

/// Opens the join screen (or the shared service) when the app is started,
/// or brought back, by a quiz QR link or a service shared with the team. Sign-in links (vivomanantial://login) are left to
/// supabase_flutter, which listens to the same stream.
void listenForQuizLinks(GoRouter router) {
  if (kIsWeb) return;
  AppLinks().uriLinkStream.listen((link) {
    final route = quizRouteFromLink(link);
    if (route == null) return;
    // After the first frame, so a cold start has a navigator to push onto.
    WidgetsBinding.instance.addPostFrameCallback((_) => router.push(route));
  }, onError: (Object error) => debugPrint('Enlace no válido: $error'));
}
