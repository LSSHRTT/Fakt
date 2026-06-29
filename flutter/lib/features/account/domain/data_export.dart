/// Construit l'export RGPD (droit à la portabilité, art. 20) des données d'un
/// utilisateur, sous une forme lisible par machine (JSON versionné).
///
/// Fonction **pure** (aucune I/O) → testable sans Supabase. Le repository fournit
/// les lignes déjà filtrées par utilisateur (RLS) et se charge d'écrire/partager.
library;

const dataExportSchemaVersion = '1.0';

Map<String, dynamic> buildDataExport({
  String? userEmail,
  required String generatedAt, // ISO 8601 (UTC)
  Map<String, dynamic>? profile,
  List<Map<String, dynamic>> bills = const [],
  List<Map<String, dynamic>> documents = const [],
  List<Map<String, dynamic>> savingsActions = const [],
  List<Map<String, dynamic>> generatedLetters = const [],
}) {
  return {
    'schema_version': dataExportSchemaVersion,
    'app': 'MyFakt',
    'generated_at': generatedAt,
    'account': {'email': userEmail},
    'profile': profile,
    'counts': {
      'bills': bills.length,
      'documents': documents.length,
      'savings_actions': savingsActions.length,
      'generated_letters': generatedLetters.length,
    },
    'bills': bills,
    'documents': documents,
    'savings_actions': savingsActions,
    'generated_letters': generatedLetters,
  };
}
