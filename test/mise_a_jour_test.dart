import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/features/settings/models/etat_mise_a_jour.dart';
import 'package:suivi_budget/core/config/saveur_application.dart';
import 'package:suivi_budget/core/config/version_application.dart';
import 'package:suivi_budget/features/settings/providers/mise_a_jour_provider.dart';
import 'package:suivi_budget/core/theme/theme_provider.dart';
import 'package:suivi_budget/features/settings/services/mise_a_jour_service.dart';
import 'package:suivi_budget/features/settings/views/profil_screen.dart';

void main() {
  group('VersionSemantique', () {
    test('parse et compare majeure, mineure, correctif et build', () {
      final VersionSemantique v100b1 = VersionSemantique.parser('1.0.0+1')!;
      final VersionSemantique v100b2 = VersionSemantique.parser('v1.0.0+2')!;
      final VersionSemantique v101 = VersionSemantique.parser('v1.0.1')!;
      final VersionSemantique v110 = VersionSemantique.parser('1.1.0+1')!;
      final VersionSemantique v200 = VersionSemantique.parser('V2.0.0')!;

      expect(v100b2.estPlusRecenteQue(v100b1), isTrue);
      expect(v100b1.estPlusRecenteQue(v100b2), isFalse);
      expect(v101.estPlusRecenteQue(v100b2), isTrue);
      expect(v110.estPlusRecenteQue(v101), isTrue);
      expect(v200.estPlusRecenteQue(v110), isTrue);
      expect(v101.estPlusRecenteQue(v101), isFalse);
      // Une installation Android split-per-abi (ex. 1.0.0+2060) détecte bien 1.1.0+65
      expect(
        VersionSemantique.parser('v1.1.0+65')!.estPlusRecenteQue(
          VersionSemantique.parser('1.0.0+2060')!,
        ),
        isTrue,
      );
      expect(VersionSemantique.parser('dev'), isNull);
      expect(VersionSemantique.parser(''), isNull);
    });

    test(
      'VersionApplication.formater tolère un buildNumber vide (web/desktop)',
      () {
        expect(VersionApplication.formater('1.0.0', '1'), '1.0.0+1');
        expect(VersionApplication.formater('1.0.0', ''), '1.0.0');
        expect(
          VersionSemantique.parser(VersionApplication.formater('1.0.0', '')),
          const VersionSemantique(majeure: 1, mineure: 0, correctif: 0),
        );
      },
    );
  });

  group('MiseAJourService', () {
    for (final (chemin, build, disponible) in [
      ('/myBudget/dev/', '42', true),
      ('/myBudget/dev/', '41', false),
      ('/myBudget/', '40', false),
    ]) {
      test(
        'compare le build Web chargé au manifeste $chemin ($build)',
        () async {
          final service = MiseAJourService(
            baseWeb: Uri.parse('https://exemple.test$chemin'),
            lireVersionLocale: () async => '1.0.0+41',
            client: MockClient((requete) async {
              expect(requete.url.host, 'exemple.test');
              expect(requete.url.path, '${chemin}version.json');
              expect(requete.url.queryParameters['v'], isNotEmpty);
              return http.Response(
                jsonEncode({'version': '1.0.0', 'build_number': build}),
                200,
              );
            }),
          );

          final etat = await service.verifier();
          if (disponible) {
            expect(etat, isA<MiseAJourWebDisponible>());
            expect(
              (etat as MiseAJourWebDisponible).versionDistante,
              '1.0.0+42',
            );
          } else {
            expect(etat, isA<MiseAJourAJour>());
            expect((etat as MiseAJourAJour).versionLocale, '1.0.0+41');
          }
        },
      );
    }

    for (final (versionLocale, miseAJourDisponible) in [
      ('1.0.0+39', true),
      ('1.0.0+40', false),
      ('1.0.0+41', false),
    ]) {
      test(
        'compare le build Dev $versionLocale au build publié sous dev',
        () async {
          final service = MiseAJourService(
            saveur: SaveurApplication.dev,
            lireVersionLocale: () async => versionLocale,
            client: MockClient((requete) async {
              expect(
                requete.url.path,
                '/repos/Idjibo33/myBudget/releases/tags/dev',
              );
              return http.Response(
                jsonEncode({
                  'tag_name': 'dev',
                  'name': 'MyBudget Dev (1.0.0+40)',
                  'html_url':
                      'https://github.com/Idjibo33/myBudget/releases/tag/dev',
                  'prerelease': true,
                }),
                200,
              );
            }),
          );

          final etat = await service.verifier();
          if (miseAJourDisponible) {
            expect(etat, isA<MiseAJourDisponible>());
            final disponible = etat as MiseAJourDisponible;
            expect(disponible.versionDistante, '1.0.0+40');
            expect(disponible.urlTelechargement, endsWith('/releases/tag/dev'));
          } else {
            expect(etat, isA<MiseAJourAJour>());
          }
        },
      );
    }

    test(
      'retourne MiseAJourDisponible lorsqu’une release plus récente existe',
      () async {
        final MockClient client = MockClient((request) async {
          expect(request.headers['Accept'], 'application/vnd.github+json');
          expect(
            request.url.path,
            '/repos/Idjibo33/myBudget/releases/latest',
          );
          return http.Response(
            jsonEncode({
              'tag_name': 'v1.2.0+15',
              'html_url':
                  'https://github.com/Idjibo33/myBudget/releases/tag/v1.2.0+15',
              'body': 'Nouveaux rappels locaux.',
            }),
            200,
          );
        });

        final MiseAJourService service = MiseAJourService(
          client: client,
          saveur: SaveurApplication.prod,
          lireVersionLocale: () async => '1.0.0+1',
        );

        final EtatMiseAJour etat = await service.verifier();
        expect(etat, isA<MiseAJourDisponible>());
        final MiseAJourDisponible dispo = etat as MiseAJourDisponible;
        expect(dispo.versionLocale, '1.0.0+1');
        expect(dispo.versionDistante, '1.2.0+15');
        expect(
          dispo.urlTelechargement,
          'https://github.com/Idjibo33/myBudget/releases/tag/v1.2.0+15',
        );
        expect(dispo.notes, 'Nouveaux rappels locaux.');
      },
    );

    test('retourne MiseAJourAJour quand la version locale est à jour', () async {
      final MockClient client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.0.0+1',
            'html_url':
                'https://github.com/Idjibo33/myBudget/releases/tag/v1.0.0+1',
          }),
          200,
        );
      });

      final MiseAJourService service = MiseAJourService(
        client: client,
        lireVersionLocale: () async => '1.0.0+1',
      );

      final EtatMiseAJour etat = await service.verifier();
      expect(etat, isA<MiseAJourAJour>());
      expect((etat as MiseAJourAJour).versionLocale, '1.0.0+1');
    });

    test(
      'retourne un message clair sur 404, 500, erreur réseau ou JSON invalide',
      () async {
        final MiseAJourService service404 = MiseAJourService(
          client: MockClient((_) async => http.Response('Not Found', 404)),
          lireVersionLocale: () async => '1.0.0+1',
        );
        expect(
          (await service404.verifier() as MiseAJourErreur).message,
          contains('Aucune version officielle'),
        );

        final MiseAJourService service500 = MiseAJourService(
          client: MockClient((_) async => http.Response('Error', 500)),
          lireVersionLocale: () async => '1.0.0+1',
        );
        expect(
          (await service500.verifier() as MiseAJourErreur).message,
          contains('500'),
        );

        final MiseAJourService serviceReseau = MiseAJourService(
          client: MockClient(
            (_) async => throw http.ClientException('offline'),
          ),
          lireVersionLocale: () async => '1.0.0+1',
        );
        expect(
          (await serviceReseau.verifier() as MiseAJourErreur).message,
          contains('connexion'),
        );

        final MiseAJourService serviceJson = MiseAJourService(
          client: MockClient((_) async => http.Response('{invalide', 200)),
          lireVersionLocale: () async => '1.0.0+1',
        );
        expect(await serviceJson.verifier(), isA<MiseAJourErreur>());
      },
    );
  });

  group('MiseAJourProvider & ProfilScreen', () {
    test(
      'aucune requête au démarrage et ignore les doubles clics concurrents',
      () async {
        int requetes = 0;
        final Completer<http.Response> completer = Completer<http.Response>();
        final MockClient client = MockClient((_) {
          requetes++;
          return completer.future;
        });

        final MiseAJourProvider provider = MiseAJourProvider(
          service: MiseAJourService(
            client: client,
            lireVersionLocale: () async => '1.0.0+1',
          ),
        );

        expect(provider.etat, isA<MiseAJourInconnue>());
        expect(requetes, 0);

        final Future<void> f1 = provider.verifier();
        final Future<void> f2 = provider.verifier();
        expect(provider.etat, isA<MiseAJourVerificationEnCours>());
        await Future<void>.delayed(Duration.zero);
        expect(requetes, 1);

        completer.complete(
          http.Response(
            jsonEncode({
              'tag_name': 'v1.0.0+1',
              'html_url':
                  'https://github.com/Idjibo33/myBudget/releases/tag/v1.0.0+1',
            }),
            200,
          ),
        );
        await Future.wait([f1, f2]);
        expect(provider.etat, isA<MiseAJourAJour>());
        expect(requetes, 1);
      },
    );

    testWidgets(
      'le bouton manuel affiche la mise à jour disponible et ouvre le lien',
      (tester) async {
        Uri? lienOuvert;
        final MiseAJourProvider provider = MiseAJourProvider(
          service: MiseAJourService(
            client: MockClient((_) async {
              return http.Response(
                jsonEncode({
                  'tag_name': 'v1.1.0+10',
                  'html_url':
                      'https://github.com/Idjibo33/myBudget/releases/tag/v1.1.0+10',
                  'body': 'Améliorations et correctifs.',
                }),
                200,
              );
            }),
            lireVersionLocale: () async => '1.0.0+1',
          ),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider<MiseAJourProvider>.value(value: provider),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: ProfilScreen(
                  onOuvrirLien: (Uri uri) async {
                    lienOuvert = uri;
                    return true;
                  },
                ),
              ),
            ),
          ),
        );

        expect(find.text('Vérifier les mises à jour'), findsOneWidget);

        await tester.ensureVisible(find.text('Vérifier les mises à jour'));
        await tester.tap(find.text('Vérifier les mises à jour'));
        await tester.pumpAndSettle();

        expect(find.text('Version v1.1.0+10 disponible'), findsOneWidget);
        expect(find.text('Voir la version sur GitHub'), findsOneWidget);

        await tester.ensureVisible(find.text('Voir la version sur GitHub'));
        await tester.tap(find.text('Voir la version sur GitHub'));
        await tester.pump();

        expect(
          lienOuvert,
          Uri.parse(
            'https://github.com/Idjibo33/myBudget/releases/tag/v1.1.0+10',
          ),
        );
      },
    );
  });
}
