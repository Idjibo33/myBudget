import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';
import 'package:suivi_budget/features/home/models/etat_authentification.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/settings/models/etat_mise_a_jour.dart';
import 'package:suivi_budget/features/settings/models/etat_rappels.dart';
import 'package:suivi_budget/core/theme/etat_theme.dart';
import 'package:suivi_budget/features/home/models/etat_visibilite_solde.dart';
import 'package:suivi_budget/features/settings/models/frequence_rappel.dart';
import 'package:suivi_budget/core/config/saveur_application.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/config/version_application.dart';
import 'package:suivi_budget/features/settings/providers/mise_a_jour_provider.dart';
import 'package:suivi_budget/features/settings/providers/rappels_provider.dart';
import 'package:suivi_budget/features/home/providers/solde_visibilite_provider.dart';
import 'package:suivi_budget/core/theme/theme_provider.dart';
import 'package:suivi_budget/features/settings/services/navigation_mise_a_jour.dart';
import 'package:suivi_budget/core/widgets/head_text_widget.dart';
import 'package:url_launcher/url_launcher.dart';

/// Page Réglages affichée dans le tiroir de l'accueil ou comme onglet de la
/// navigation mobile.
///
/// Elle rassemble le choix d’apparence, les rappels locaux,
/// la vérification manuelle de mise à jour et les informations de confidentialité.
class ProfilScreen extends StatelessWidget {
  /// Valeur injectable pour les tests : lorsqu'elle est fournie, aucune
  /// dépendance à la plateforme n'est requise.
  final String? version;

  /// Action de fermeture lorsque les réglages sont présentés dans un tiroir.
  final VoidCallback? onFermer;

  /// Ouverture de lien injectable pour les tests de mise à jour.
  final Future<bool> Function(Uri uri)? onOuvrirLien;

  final EtatAuthentification? etatAuthentification;

  const ProfilScreen({
    super.key,
    this.version,
    this.onFermer,
    this.onOuvrirLien,
    this.etatAuthentification,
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
    final SoldeVisibiliteProvider? soldeVisibilite =
        _providerOptionnel<SoldeVisibiliteProvider>(context);
    final RappelsProvider? rappels = _providerOptionnel<RappelsProvider>(
      context,
    );
    final MiseAJourProvider? miseAJour = _providerOptionnel<MiseAJourProvider>(
      context,
    );

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: headTextWidget(texte: 'Réglages'),
                    ),
                  ),
                  if (onFermer != null)
                    IconButton(
                      tooltip: 'Fermer',
                      onPressed: onFermer,
                      icon: const Icon(PhosphorIconsRegular.x),
                    ),
                ],
              ),
              Text(
                'Vos données restent sur cet appareil.',
                style: Styles.texteCorps.copyWith(
                  color: Styles.texteSecondaire(context),
                ),
              ),
              const Gap(24),
              _Section(
                titre: 'Apparence',
                icone: PhosphorIconsRegular.palette,
                enfant: _ChoixReglage<ModeTheme>(
                  options: ModeTheme.values,
                  valeur: theme.mode,
                  libelle: (mode) => mode.libelle,
                  icone: (mode) => mode.icone,
                  choisir: theme.choisir,
                ),
              ),
              if (soldeVisibilite != null) ...[
                const Gap(16),
                _Section(
                  titre: 'Solde à l’ouverture',
                  icone: soldeVisibilite.preferenceDemarrage.icone,
                  enfant: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ChoixReglage<EtatVisibiliteSolde>(
                        options: EtatVisibiliteSolde.values,
                        valeur: soldeVisibilite.preferenceDemarrage,
                        libelle: (option) => option.libelle,
                        icone: (option) => option.icone,
                        choisir: soldeVisibilite.definirPreferenceDemarrage,
                      ),
                      const Gap(6),
                      Text(
                        soldeVisibilite
                            .preferenceDemarrage
                            .descriptionDemarrage,
                        style: Styles.texteCorps.copyWith(
                          fontSize: 12,
                          color: Styles.texteSecondaire(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (rappels != null) ...[
                const Gap(16),
                _SectionRappels(rappels: rappels),
              ],
              const Gap(16),
              _Section(
                titre: 'Sécurité',
                icone: PhosphorIconsRegular.fingerprint,
                enfant: _LigneInfo(
                  icone: PhosphorIconsRegular.lockSimple,
                  titre: switch (etatAuthentification) {
                    EtatAuthentificationAccordee() ||
                    EtatAuthentificationRefusee() =>
                      'Protection biométrique active',
                    EtatAuthentificationVerification() =>
                      'Vérification en cours…',
                    EtatAuthentificationIgnoree() ||
                    null => 'Protection biométrique indisponible',
                  },
                  description: switch (etatAuthentification) {
                    EtatAuthentificationAccordee() ||
                    EtatAuthentificationRefusee() =>
                      'L’accès à l’accueil requiert une authentification sur cet appareil.',
                    EtatAuthentificationVerification() =>
                      'MyBudget vérifie la protection à l’ouverture.',
                    EtatAuthentificationIgnoree() || null =>
                      kIsWeb
                          ? 'La version web s’ouvre sans vérification biométrique.'
                          : 'MyBudget s’ouvre sans vérification biométrique si aucune biométrie utilisable n’est configurée.',
                  },
                ),
              ),
              const Gap(16),
              if (miseAJour != null)
                _SectionMiseAJour(
                  miseAJour: miseAJour,
                  onOuvrirLien: onOuvrirLien,
                  version: version,
                )
              else
                _VersionApplication(version: version),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionRappels extends StatefulWidget {
  final RappelsProvider rappels;

  const _SectionRappels({required this.rappels});

  @override
  State<_SectionRappels> createState() => _SectionRappelsState();
}

class _SectionRappelsState extends State<_SectionRappels> {
  RappelsProvider get rappels => widget.rappels;

  late final AppLifecycleListener _cycleDeVie;

  @override
  void initState() {
    super.initState();
    _cycleDeVie = AppLifecycleListener(
      onResume: () => rappels.actualiserPermission(),
    );
  }

  @override
  void dispose() {
    _cycleDeVie.dispose();
    super.dispose();
  }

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
    final DateTime? prochainRappel = rappels.prochainRappelSaisie;

    return _Section(
      titre: 'Rappels',
      icone: PhosphorIconsRegular.bell,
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
                  ? prochainRappel == null
                        ? prefs.resumeSaisie()
                        : 'Prochain rappel le '
                              '${DateFormat('dd/MM/yyyy').format(prochainRappel)}'
                              ' à ${prefs.heureFormatee}'
                  : 'Vous rappelle de noter vos dépenses et revenus.',
              style: Styles.texteCorps.copyWith(
                fontSize: 12,
                color: Styles.texteSecondaire(context),
              ),
            ),
            value: prefs.saisieActive,
            onChanged: supporte
                ? (bool valeur) {
                    Haptiques.selection();
                    rappels.basculerRappelSaisie(valeur);
                  }
                : null,
          ),
          if (rappels.rappelBloque(TypeRappel.saisie))
            _messagePermission(context),
          if (prefs.saisieActive) ...[
            const Gap(8),
            _ChoixReglage<FrequenceRappel>(
              options: FrequenceRappel.values,
              valeur: prefs.frequence,
              libelle: (frequence) => frequence.libelle,
              choisir: rappels.modifierFrequence,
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
                        onSelected: (_) {
                          if (prefs.jourSemaine != jour) {
                            Haptiques.selection();
                          }
                          rappels.modifierJourSemaine(jour);
                        },
                      ),
                  ],
                ),
              ],
              FrequenceRappel.mensuel => <Widget>[
                const Gap(12),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  key: ValueKey<int>(prefs.jourMois),
                  initialValue: prefs.jourMois,
                  decoration: const InputDecoration(labelText: 'Jour du mois'),
                  items: [
                    for (int jour = 1; jour <= 31; jour++)
                      DropdownMenuItem<int>(
                        value: jour,
                        child: Text(jour == 1 ? '1er du mois' : 'Le $jour'),
                      ),
                  ],
                  onChanged: (int? jour) {
                    if (jour != null) {
                      if (jour != prefs.jourMois) Haptiques.selection();
                      rappels.modifierJourMois(jour);
                    }
                  },
                ),
                const Gap(6),
                const Text(
                  'Si le jour choisi manque ce mois-ci, la prochaine échéance tombe le dernier jour du mois.',
                ),
              ],
            },
            const Gap(12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(
                  'Heure du rappel',
                  style: Styles.texteCorps.copyWith(
                    color: Styles.texteSecondaire(context),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    Haptiques.leger();
                    final TimeOfDay? choisie = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: prefs.heure,
                        minute: prefs.minute,
                      ),
                    );
                    if (choisie != null) {
                      Haptiques.selection();
                      await rappels.modifierHeure(choisie);
                    }
                  },
                  icon: const Icon(PhosphorIconsRegular.clock, size: 18),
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
              'Un rappel 7 jours puis 1 jour avant la date cible.',
              style: Styles.texteCorps.copyWith(
                fontSize: 12,
                color: Styles.texteSecondaire(context),
              ),
            ),
            value: prefs.echeancesEpargneActives,
            onChanged: supporte
                ? (bool valeur) {
                    Haptiques.selection();
                    rappels.basculerRappelsEpargne(valeur);
                  }
                : null,
          ),
          if (rappels.rappelBloque(TypeRappel.epargne) &&
              !rappels.rappelBloque(TypeRappel.saisie))
            _messagePermission(context),
          if (!supporte)
            const Text('Les rappels ne sont pas disponibles sur cet appareil.'),
        ],
      ),
    );
  }

  Widget _messagePermission(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: const Text(
            'Notifications bloquées dans les réglages de l’appareil.',
          ),
        ),
        if (rappels.peutOuvrirReglages)
          TextButton(
            onPressed: () async {
              Haptiques.leger();
              final ouvert = await rappels.ouvrirReglages();
              if (!ouvert && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Ouvrez les réglages de l’appareil et autorisez les notifications de MyBudget.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Ouvrir les réglages'),
          ),
      ],
    );
  }
}

class _SectionMiseAJour extends StatelessWidget {
  final MiseAJourProvider miseAJour;
  final Future<bool> Function(Uri uri)? onOuvrirLien;

  final String? version;

  const _SectionMiseAJour({
    required this.miseAJour,
    this.onOuvrirLien,
    this.version,
  });

  Future<bool> _ouvrir(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }
    try {
      final ouvrir = onOuvrirLien;
      return ouvrir != null
          ? await ouvrir(uri)
          : await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final EtatMiseAJour etat = miseAJour.etat;

    return _Section(
      titre: 'Mises à jour',
      icone: PhosphorIconsRegular.arrowCircleUp,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _VersionApplication(version: version),
          const Gap(8),
          OutlinedButton.icon(
            onPressed: etat.enCours
                ? null
                : () {
                    Haptiques.leger();
                    miseAJour.verifier();
                  },
            icon: etat.enCours
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(PhosphorIconsRegular.arrowsClockwise, size: 18),
            label: Text(
              etat.enCours
                  ? 'Vérification en cours…'
                  : 'Vérifier les mises à jour',
            ),
          ),
          const Gap(12),
          switch (etat) {
            MiseAJourInconnue() => Text(
              kIsWeb
                  ? 'Vérifie si une version plus récente est disponible sur ce site.'
                  : switch (saveurApplication) {
                      SaveurApplication.dev =>
                        'Recherche la dernière préversion Dev sur GitHub à votre demande.',
                      SaveurApplication.prod =>
                        'Recherche la dernière version officielle sur GitHub à votre demande.',
                    },
              style: Styles.texteCorps.copyWith(
                fontSize: 12,
                color: Styles.texteSecondaire(context),
              ),
            ),
            MiseAJourVerificationEnCours() => Text(
              'Recherche d’une nouvelle version…',
              style: Styles.texteCorps.copyWith(
                fontSize: 12,
                color: Styles.texteSecondaire(context),
              ),
            ),
            MiseAJourAJour(:final String versionLocale) => _LigneInfo(
              icone: PhosphorIconsRegular.checkCircle,
              titre: 'Application à jour',
              description:
                  'Vous utilisez déjà la dernière version (v$versionLocale).',
            ),
            MiseAJourWebDisponible(:final versionDistante) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LigneInfo(
                  icone: PhosphorIconsRegular.sparkle,
                  titre: 'Version v$versionDistante disponible',
                  description:
                      'Actualisez la page pour charger la nouvelle version.',
                ),
                const Gap(12),
                FilledButton.icon(
                  onPressed: actualiserApplicationWeb,
                  icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
                  label: const Text('Actualiser l’application'),
                ),
              ],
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
                    icone: PhosphorIconsRegular.sparkle,
                    titre: 'Version v$versionDistante disponible',
                    description: 'Les fichiers d’installation sont sur GitHub.',
                  ),
                  const Gap(12),
                  FilledButton.icon(
                    onPressed: () async {
                      final ouvert = await _ouvrir(urlTelechargement);
                      if (!ouvert && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Impossible d’ouvrir GitHub. Réessayez.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(PhosphorIconsRegular.arrowSquareOut, size: 18),
                    label: const Text('Voir la version sur GitHub'),
                  ),
                  if (notes != null)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Notes de version'),
                      children: [SelectableText(notes)],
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
  late String _libelle =
      widget.version ??
      VersionApplication.versionCompilee ??
      VersionApplication.libelleParDefaut;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb &&
        widget.version == null &&
        VersionApplication.versionCompilee == null) {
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
    return Wrap(
      spacing: 4,
      children: [
        Text(saveurApplication.nomAffiche, style: style),
        Text('· v$_libelle', style: style),
      ],
    );
  }
}

class _ChoixReglage<T> extends StatelessWidget {
  final List<T> options;
  final T valeur;
  final String Function(T) libelle;
  final IconData Function(T)? icone;
  final ValueChanged<T> choisir;

  const _ChoixReglage({
    required this.options,
    required this.valeur,
    required this.libelle,
    this.icone,
    required this.choisir,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final option in options)
        ChoiceChip(
          label: icone == null
              ? Text(libelle(option))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(child: Icon(icone!(option), size: 18)),
                    const Gap(6),
                    Flexible(child: Text(libelle(option))),
                  ],
                ),
          materialTapTargetSize: MaterialTapTargetSize.padded,
          selected: option == valeur,
          onSelected: (selectionne) {
            if (selectionne) {
              Haptiques.selection();
              choisir(option);
            }
          },
        ),
    ],
  );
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        const Gap(16),
        Semantics(
          header: true,
          child: Row(
            children: [
              Icon(icone, size: 20, color: couleurs.primary),
              const Gap(10),
              Expanded(child: Text(titre, style: Styles.texteTitre)),
            ],
          ),
        ),
        const Gap(8),
        enfant,
      ],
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
