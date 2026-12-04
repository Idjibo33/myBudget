import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/constants.dart';
import 'package:suivi_budget/models/etats/etat_mise_a_jour.dart';
import 'package:suivi_budget/models/etats/etat_rappels.dart';
import 'package:suivi_budget/models/etats/etat_theme.dart';
import 'package:suivi_budget/models/etats/frequence_rappel.dart';
import 'package:suivi_budget/models/etats/saveur_application.dart';
import 'package:suivi_budget/models/version_application.dart';
import 'package:suivi_budget/providers/mise_a_jour_provider.dart';
import 'package:suivi_budget/providers/rappels_provider.dart';
import 'package:suivi_budget/providers/theme_provider.dart';
import 'package:suivi_budget/views/widgets/head_text_widget.dart';
import 'package:url_launcher/url_launcher.dart';

/// Page de profil affichée dans le tiroir de l'accueil ou comme onglet de la
/// navigation mobile.
///
/// Elle rassemble l'identité locale, le choix d'apparence, les rappels locaux,
/// la vérification manuelle de mise à jour et les informations de confidentialité.
class ProfilScreen extends StatelessWidget {
  /// Valeur injectable pour les tests : lorsqu'elle est fournie, aucune
  /// dépendance à la plateforme n'est requise.
  final String? version;

  /// Fermeture propre à l'usage en onglet mobile. Sans callback, le bouton
  /// ferme le tiroir qui contient l'écran.
  final VoidCallback? onFermer;

  /// Ouverture de lien injectable pour les tests de mise à jour.
  final Future<bool> Function(Uri uri)? onOuvrirLien;

  const ProfilScreen({
    super.key,
    this.version,
    this.onFermer,
    this.onOuvrirLien,
  });

  static T? _providerOptionnel<T>(BuildContext context) {
    try {
      return Provider.of<T>(context);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeProvider theme = context.watch<ThemeProvider>();
    final RappelsProvider? rappels = _providerOptionnel<RappelsProvider>(
      context,
    );
    final MiseAJourProvider? miseAJour = _providerOptionnel<MiseAJourProvider>(
      context,
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 108),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                headTextWidget(texte: "Profil"),
                IconButton(
                  tooltip: 'Fermer',
                  onPressed:
                      onFermer ?? () => Scaffold.of(context).closeDrawer(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Gap(24),
            const _CarteIdentite(),
            const Gap(24),
            _Section(
              titre: 'Apparence',
              icone: Icons.palette_outlined,
              enfant: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Choisissez l’apparence de l’application.',
                    style: Styles.texteCorps.copyWith(
                      color: Styles.texteSecondaire(context),
                    ),
                  ),
                  const Gap(12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SegmentedButton<ModeTheme>(
                      segments: [
                        for (final ModeTheme mode in ModeTheme.values)
                          ButtonSegment<ModeTheme>(
                            value: mode,
                            label: Text(mode.libelle),
                            icon: Icon(mode.icone, size: 18),
                          ),
                      ],
                      selected: {theme.mode},
                      onSelectionChanged: (Set<ModeTheme> selection) =>
                          theme.choisir(selection.first),
                    ),
                  ),
                ],
              ),
            ),
            if (rappels != null) ...[
              const Gap(16),
              _SectionRappels(rappels: rappels),
            ],
            const Gap(16),
            _Section(
              titre: 'Sécurité',
              icone: Icons.fingerprint,
              enfant: _LigneInfo(
                icone: Icons.lock_outline,
                titre: 'Verrouillage par empreinte',
                description:
                    'Utilisé uniquement si l’appareil prend en charge la biométrie.',
              ),
            ),
            if (miseAJour != null) ...[
              const Gap(16),
              _SectionMiseAJour(
                miseAJour: miseAJour,
                onOuvrirLien: onOuvrirLien,
              ),
            ],
            const Gap(16),
            _Section(
              titre: 'À propos',
              icone: Icons.info_outline,
              enfant: Column(
                children: [
                  _LigneInfo(
                    icone: Icons.save_outlined,
                    titre: 'Stockage local',
                    description: 'Vos données restent sur cet appareil.',
                  ),
                  const Gap(12),
                  _LigneInfo(
                    icone: Icons.brightness_auto,
                    titre: 'Thèmes',
                    description: 'Clair, sombre ou selon le système.',
                  ),
                ],
              ),
            ),
            const Gap(24),
            _VersionApplication(version: version),
          ],
        ),
      ),
    );
  }
}

class _SectionRappels extends StatelessWidget {
  final RappelsProvider rappels;

  const _SectionRappels({required this.rappels});

  static const List<(int, String)> _joursCourts = <(int, String)>[
    (DateTime.monday, 'Lun'),
    (DateTime.tuesday, 'Mar'),
    (DateTime.wednesday, 'Mer'),
    (DateTime.thursday, 'Jeu'),
    (DateTime.friday, 'Ven'),
    (DateTime.saturday, 'Sam'),
    (DateTime.sunday, 'Dim'),
  ];

  @override
  Widget build(BuildContext context) {
    final PreferencesRappels prefs = rappels.preferences;
    final bool supporte = rappels.estSupporte;

    return _Section(
      titre: 'Rappels',
      icone: Icons.notifications_none_outlined,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Rappel de saisie',
              style: Styles.texteTitre.copyWith(fontSize: 14),
            ),
            subtitle: Text(
              prefs.saisieActive
                  ? prefs.resumeSaisie()
                  : 'Désactivé par défaut. Pensez à noter vos transactions.',
              style: Styles.texteCorps.copyWith(
                fontSize: 12,
                color: Styles.texteSecondaire(context),
              ),
            ),
            value: prefs.saisieActive,
            onChanged: supporte
                ? (bool valeur) => rappels.basculerRappelSaisie(valeur)
                : null,
          ),
          if (prefs.saisieActive) ...[
            const Gap(8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SegmentedButton<FrequenceRappel>(
                segments: [
                  for (final FrequenceRappel freq in FrequenceRappel.values)
                    ButtonSegment<FrequenceRappel>(
                      value: freq,
                      label: Text(freq.libelle),
                    ),
                ],
                selected: {prefs.frequence},
                onSelectionChanged: (Set<FrequenceRappel> selection) =>
                    rappels.modifierFrequence(selection.first),
              ),
            ),
            ...switch (prefs.frequence) {
              FrequenceRappel.quotidien => const <Widget>[],
              FrequenceRappel.hebdomadaire => <Widget>[
                const Gap(12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (int jour, String libelle) in _joursCourts)
                      ChoiceChip(
                        label: Text(libelle),
                        selected: prefs.jourSemaine == jour,
                        onSelected: (_) => rappels.modifierJourSemaine(jour),
                      ),
                  ],
                ),
              ],
              FrequenceRappel.mensuel => <Widget>[
                const Gap(12),
                DropdownButtonFormField<int>(
                  key: ValueKey<int>(prefs.jourMois),
                  initialValue: prefs.jourMois,
                  decoration: const InputDecoration(
                    labelText: 'Jour du mois',
                  ),
                  items: [
                    for (int jour = 1; jour <= 31; jour++)
                      DropdownMenuItem<int>(
                        value: jour,
                        child: Text(jour == 1 ? '1er du mois' : 'Le $jour'),
                      ),
                  ],
                  onChanged: (int? jour) {
                    if (jour != null) {
                      rappels.modifierJourMois(jour);
                    }
                  },
                ),
              ],
            },
            const Gap(12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Heure du rappel',
                  style: Styles.texteCorps.copyWith(
                    color: Styles.texteSecondaire(context),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final TimeOfDay? choisie = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: prefs.heure,
                        minute: prefs.minute,
                      ),
                    );
                    if (choisie != null) {
                      await rappels.modifierHeure(choisie);
                    }
                  },
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text(prefs.heureFormatee),
                ),
              ],
            ),
          ],
          const Gap(8),
          const Divider(),
          const Gap(4),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Échéances d’épargne',
              style: Styles.texteTitre.copyWith(fontSize: 14),
            ),
            subtitle: Text(
              'Rappel automatique à J-7 et J-1 avant chaque date cible.',
              style: Styles.texteCorps.copyWith(
                fontSize: 12,
                color: Styles.texteSecondaire(context),
              ),
            ),
            value: prefs.echeancesEpargneActives,
            onChanged: supporte
                ? (bool valeur) => rappels.basculerRappelsEpargne(valeur)
                : null,
          ),
          ..._messagePermission(context, rappels.etatPermission),
        ],
      ),
    );
  }

  List<Widget> _messagePermission(
    BuildContext context,
    EtatPermissionRappels etat,
  ) {
    final String? message = switch (etat) {
      PermissionRappelsInconnue() || PermissionRappelsAccordee() => null,
      PermissionRappelsRefusee() =>
        'Autorisation refusée. Activez les notifications dans les réglages de l’appareil.',
      PermissionRappelsIndisponible() =>
        'Les rappels locaux ne sont pas disponibles sur cette plateforme.',
    };
    if (message == null) return const <Widget>[];
    return <Widget>[
      const Gap(8),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Styles.surfaceSecondaire(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message,
          style: Styles.texteCorps.copyWith(
            fontSize: 12,
            color: Styles.texteSecondaire(context),
          ),
        ),
      ),
    ];
  }
}

class _SectionMiseAJour extends StatelessWidget {
  final MiseAJourProvider miseAJour;
  final Future<bool> Function(Uri uri)? onOuvrirLien;

  const _SectionMiseAJour({required this.miseAJour, this.onOuvrirLien});

  Future<void> _ouvrir(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return;
    }
    try {
      if (onOuvrirLien != null) {
        await onOuvrirLien!(uri);
        return;
      }
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Aucun navigateur disponible sur l'appareil : échec silencieux sans crash.
    }
  }

  @override
  Widget build(BuildContext context) {
    final EtatMiseAJour etat = miseAJour.etat;

    return _Section(
      titre: 'Mises à jour',
      icone: Icons.system_update_outlined,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: etat.enCours ? null : () => miseAJour.verifier(),
            icon: etat.enCours
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh, size: 18),
            label: Text(
              etat.enCours
                  ? 'Vérification en cours…'
                  : 'Vérifier les mises à jour',
            ),
          ),
          const Gap(12),
          switch (etat) {
            MiseAJourInconnue() => Text(
                'Vérification manuelle via GitHub Releases. Aucune requête automatique.',
                style: Styles.texteCorps.copyWith(
                  fontSize: 12,
                  color: Styles.texteSecondaire(context),
                ),
              ),
            MiseAJourVerificationEnCours() => Text(
                'Consultation de GitHub Releases…',
                style: Styles.texteCorps.copyWith(
                  fontSize: 12,
                  color: Styles.texteSecondaire(context),
                ),
              ),
            MiseAJourAJour(:final String versionLocale) => _LigneInfo(
                icone: Icons.check_circle_outline,
                titre: 'Application à jour',
                description:
                    'Vous utilisez déjà la dernière version (v$versionLocale).',
              ),
            MiseAJourDisponible(
              :final String versionDistante,
              :final String urlTelechargement,
              :final String? notes,
            ) =>
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _LigneInfo(
                    icone: Icons.new_releases_outlined,
                    titre: 'Version v$versionDistante disponible',
                    description: notes ??
                        'Une nouvelle version est prête au téléchargement sur GitHub Releases.',
                  ),
                  const Gap(12),
                  FilledButton.icon(
                    onPressed: () => _ouvrir(urlTelechargement),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text('Télécharger v$versionDistante'),
                  ),
                ],
              ),
            MiseAJourErreur(:final String message) => Text(
                message,
                style: Styles.texteCorps.copyWith(
                  fontSize: 12,
                  color: Styles.texteSecondaire(context),
                ),
              ),
          },
        ],
      ),
    );
  }
}

/// Affiche le nom et la version de l'application.
///
/// La version injectée est utilisée telle quelle (tests, aperçus). Sinon, on
/// interroge `PackageInfo` et on retombe sur [VersionApplication.libelleParDefaut]
/// si la plateforme n'est pas disponible.
class _VersionApplication extends StatefulWidget {
  final String? version;

  const _VersionApplication({this.version});

  @override
  State<_VersionApplication> createState() => _VersionApplicationState();
}

class _VersionApplicationState extends State<_VersionApplication> {
  late String _libelle = widget.version ?? VersionApplication.libelleParDefaut;

  @override
  void initState() {
    super.initState();
    if (widget.version == null) {
      _chargerVersionPlateforme();
    }
  }

  Future<void> _chargerVersionPlateforme() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      if (!mounted) {
        return;
      }
      setState(() {
        _libelle = VersionApplication.formater(info.version, info.buildNumber);
      });
    } catch (_) {
      // Pas de canal plateforme (tests, web non initialisé) : on conserve la
      // valeur par défaut documentée, déjà affichée.
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle style = Styles.texteCorps.copyWith(
      color: Styles.texteSecondaire(context),
    );
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(saveurApplication.nomAffiche, style: style),
          const Gap(4),
          Text('· v$_libelle', style: style),
        ],
      ),
    );
  }
}

class _CarteIdentite extends StatelessWidget {
  const _CarteIdentite();

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Styles.surfaceSecondaire(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: couleurs.primaryContainer,
            child: Icon(
              Icons.person_outline,
              size: 38,
              color: couleurs.onPrimaryContainer,
            ),
          ),
          const Gap(14),
          Text(
            'Utilisateur local',
            style: Styles.texteEnTete.copyWith(fontSize: 18),
            textAlign: TextAlign.center,
          ),
          const Gap(4),
          Text(
            'Données conservées sur cet appareil',
            style: Styles.texteCorps.copyWith(
              color: Styles.texteSecondaire(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String titre;
  final IconData icone;
  final Widget enfant;

  const _Section({
    required this.titre,
    required this.icone,
    required this.enfant,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Styles.bordure(context)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icone, size: 20, color: couleurs.primary),
              const Gap(10),
              Text(titre, style: Styles.texteTitre),
            ],
          ),
          const Gap(14),
          enfant,
        ],
      ),
    );
  }
}

class _LigneInfo extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String description;

  const _LigneInfo({
    required this.icone,
    required this.titre,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 20, color: Styles.texteSecondaire(context)),
        const Gap(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre, style: Styles.texteTitre.copyWith(fontSize: 14)),
              const Gap(2),
              Text(
                description,
                style: Styles.texteCorps.copyWith(
                  fontSize: 12,
                  color: Styles.texteSecondaire(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
