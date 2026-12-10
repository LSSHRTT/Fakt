import 'package:flutter/foundation.dart';

/// Textes et liens qui dépendent du store : App Store sur iPhone, Google Play
/// sur Android. Lu via [defaultTargetPlatform] (surchargeable dans les tests).
class StorePlatform {
  const StorePlatform._({
    required this.isAndroid,
    required this.storeName,
    required this.accountName,
    required this.manageSubscriptionsUrl,
    required this.cancelHint,
    required this.legal,
    required this.paymentChecks,
    required this.cameraSteps,
    required this.appUpToDate,
  });

  static StorePlatform get current =>
      defaultTargetPlatform == TargetPlatform.android ? android : ios;

  final bool isAndroid;

  /// « l’App Store » / « Google Play », pour une phrase.
  final String storeName;

  /// « compte Apple » / « compte Google ».
  final String accountName;

  final String manageSubscriptionsUrl;

  /// Où annuler l'abonnement (avantage « Sans engagement »).
  final String cancelHint;

  /// Mentions de l'abonnement sous le bouton d'achat (exigées par les stores).
  final String Function({required bool trial}) legal;

  /// À vérifier quand un paiement échoue.
  final List<String> paymentChecks;

  /// Réactiver l'appareil photo.
  final List<String> cameraSteps;

  final String appUpToDate;

  static final ios = StorePlatform._(
    isAndroid: false,
    storeName: 'l’App Store',
    accountName: 'compte Apple',
    manageSubscriptionsUrl: 'https://apps.apple.com/account/subscriptions',
    cancelHint: 'Annulable à tout moment dans Réglages.',
    legal: ({required bool trial}) =>
        'Le paiement est débité sur ton compte Apple ${trial ? 'à la fin de l’essai gratuit' : 'à la confirmation de l’achat'}. '
        'L’abonnement se renouvelle automatiquement au même prix, sauf s’il est annulé au moins 24 heures avant '
        'la fin de la période en cours. Gère ou annule-le dans Réglages › ton nom › Abonnements.',
    paymentChecks: const [
      'Ta connexion internet fonctionne',
      'Un moyen de paiement valide est enregistré : Réglages › ton nom › Paiement et livraison',
      'Les achats intégrés sont autorisés : Réglages › Temps d’écran › Restrictions',
    ],
    cameraSteps: const [
      'Ouvre Réglages › MyFakt',
      'Active « Appareil photo »',
      'Reviens ici et réessaie',
    ],
    appUpToDate: 'L’app est à jour (App Store)',
  );

  static final android = StorePlatform._(
    isAndroid: true,
    storeName: 'Google Play',
    accountName: 'compte Google',
    manageSubscriptionsUrl:
        'https://play.google.com/store/account/subscriptions?package=com.valentindelaunay.fakt',
    cancelHint: 'Annulable à tout moment dans Google Play.',
    legal: ({required bool trial}) =>
        'Le paiement est débité sur ton compte Google Play ${trial ? 'à la fin de l’essai gratuit' : 'à la confirmation de l’achat'}. '
        'L’abonnement se renouvelle automatiquement au même prix, sauf s’il est annulé avant '
        'la fin de la période en cours. Gère ou annule-le dans Google Play › Paiements et abonnements › Abonnements.',
    paymentChecks: const [
      'Ta connexion internet fonctionne',
      'Un moyen de paiement valide est enregistré : Google Play › Paiements et abonnements',
      'Les achats ne sont pas bloqués par le contrôle parental de Google Play',
    ],
    cameraSteps: const [
      'Ouvre Paramètres › Applications › MyFakt',
      'Autorise l’appareil photo',
      'Reviens ici et réessaie',
    ],
    appUpToDate: 'L’app est à jour (Google Play)',
  );
}
