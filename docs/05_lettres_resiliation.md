# MyFakt — Lettres de résiliation (templates + génération PDF)

> L'action concrète qui transforme l'analyse en valeur. Les templates s'appuient sur le bon cadre légal selon la catégorie (vérifié en juin 2026 — voir Sources). Garder les fondements juridiques à jour : c'est un argument de confiance fort.

---

## 1. Cadre légal par catégorie (à connaître pour bien router l'utilisateur)

| Catégorie | Cadre | Quand peut-on résilier ? | Préavis | Qui fait la démarche |
|---|---|---|---|---|
| **Électricité / Gaz** (résidentiel) | Art. L.224-15 Code conso | **À tout moment**, sans engagement | **Aucun** préavis, gratuit | En cas de changement, le **nouveau** fournisseur résilie l'ancien |
| **Assurance auto / habitation / affinitaire** | **Loi Hamon** (2015) | **Après 1 an** de contrat, à tout moment | **1 mois** après réception | Le **nouvel** assureur peut s'en charger |
| **Assurance santé / mutuelle** | Loi du 14/07/2019, **résiliation infra-annuelle** (effective 01/12/2020) | **Après 1 an**, à tout moment | Prise d'effet **1 mois** après réception | Le nouvel organisme peut s'en charger |
| **Assurance (avant 1 an)** | **Loi Chatel** | À l'échéance annuelle si l'avis d'échéance est tardif/absent | Selon avis | Soi-même |
| **Télécom mobile / box** | **Loi Chatel** + Code conso | Sans engagement : à tout moment. Avec engagement (≤24 mois) : voir frais | **10 jours** min | Soi-même (le nouvel opérateur gère la portabilité du n°) |
| **Eau / Banque / Autre** | Pas de cadre légal de résiliation dédié | Selon le contrat (déménagement, clôture de compte…) | **Préavis contractuel** | Soi-même |

> **Implémentation** (`letter_templates.dart`) : `eau`, `banque` et `autre` utilisent une lettre **générique neutre** qui **n'invoque aucune loi inapplicable** et s'en remet au préavis du contrat — plutôt qu'un faux courrier « énergie » ou « Chatel ». `energie_duale` suit le cadre énergie.

> Bonus produit : depuis le **1er juin 2023** (décret 2023-182), tout service souscrit **en ligne** doit proposer une **résiliation en 3 clics** depuis l'espace client. MyFakt peut donc, selon le cas, **soit générer une lettre, soit rediriger** l'utilisateur vers ce parcours en ligne — souvent plus rapide.

---

## 2. Variables des templates

Champs disponibles depuis `bills` + `profiles` (docs 01/02). Placeholders `{{...}}` remplacés à la génération.

```
{{customer_name}}        profiles.full_name
{{customer_address}}     (saisi par l'utilisateur si absent)
{{postal_code}}          profiles.postal_code
{{provider_name}}        bills.provider_raw_name / providers.name
{{provider_address}}     providers (adresse résiliation) — à renseigner
{{contract_number}}      bills.raw_extraction -> contract_number
{{plan_name}}            bills.plan_name
{{today}}                date du jour
{{effective_date}}       date souhaitée de résiliation (calculée selon préavis)
{{city}}                 ville de l'utilisateur
```

---

## 3. Templates

### 3a. Énergie (électricité / gaz) — sans préavis

```
{{customer_name}}
{{customer_address}}
{{postal_code}} {{city}}

{{provider_name}}
{{provider_address}}

À {{city}}, le {{today}}

Objet : Résiliation de mon contrat de fourniture d'énergie
Référence client : {{contract_number}}

Madame, Monsieur,

Par la présente, je vous informe de ma décision de résilier mon contrat de
fourniture d'énergie ({{plan_name}}) référencé ci-dessus.

S'agissant d'un contrat résidentiel sans engagement, cette résiliation
intervient sans frais ni préavis, conformément à l'article L.224-15 du Code
de la consommation. Je vous demande de la prendre en compte à la date du
{{effective_date}}.

Je vous remercie de me transmettre une facture de clôture ainsi que, le cas
échéant, le remboursement du trop-perçu sur mon contrat.

Je vous prie d'agréer, Madame, Monsieur, l'expression de mes salutations
distinguées.

{{customer_name}}
```

### 3b. Assurance auto / habitation — Loi Hamon (après 1 an)

```
{{customer_name}}
{{customer_address}}
{{postal_code}} {{city}}

{{provider_name}}
{{provider_address}}

À {{city}}, le {{today}}

Objet : Résiliation de mon contrat d'assurance (Loi Hamon)
Numéro de contrat : {{contract_number}}

Lettre recommandée avec accusé de réception

Madame, Monsieur,

Mon contrat d'assurance {{plan_name}} étant souscrit depuis plus d'un an, je
souhaite y mettre fin en application de la loi n° 2014-344 du 17 mars 2014
(loi Hamon), qui autorise la résiliation à tout moment, sans frais ni pénalité.

La résiliation prendra effet un mois après la réception de la présente.
Je vous remercie de me confirmer la date de prise d'effet et de me rembourser
la fraction de cotisation correspondant à la période non couverte.

Je vous prie d'agréer, Madame, Monsieur, mes salutations distinguées.

{{customer_name}}
```

### 3c. Mutuelle / complémentaire santé — résiliation infra-annuelle (après 1 an)

```
[en-tête identique]

Objet : Résiliation de mon contrat de complémentaire santé
Numéro d'adhérent : {{contract_number}}

Lettre recommandée avec accusé de réception

Madame, Monsieur,

Mon contrat étant souscrit depuis plus d'un an, je vous notifie sa résiliation
au titre du droit de résiliation infra-annuelle (loi n° 2019-733 du 14 juillet
2019), qui permet de résilier à tout moment, sans frais ni pénalité.

La résiliation prendra effet un mois après réception de cette demande. Je vous
remercie de m'en confirmer la date et de procéder au remboursement éventuel du
trop-perçu.

Salutations distinguées,
{{customer_name}}
```

### 3d. Télécom (mobile / box) — Loi Chatel

```
[en-tête identique]

Objet : Résiliation de mon abonnement {{plan_name}}
Numéro de ligne / client : {{contract_number}}

Madame, Monsieur,

Je vous demande de résilier mon abonnement référencé ci-dessus. La résiliation
prendra effet à l'issue du préavis légal de 10 jours à compter de la réception
de ce courrier.
[Si engagement en cours : Je vous remercie de m'indiquer le montant éventuel des
frais de résiliation anticipée restant dus.]
[Si portabilité : Je conserverai mon numéro via le RIO communiqué à mon nouvel
opérateur.]

Salutations distinguées,
{{customer_name}}
```

> Note : pour énergie, auto/habitation et santé, préciser dans l'app que **le plus simple est souvent de laisser le nouveau fournisseur/assureur gérer la résiliation**. La lettre reste utile pour résilier sans souscrire ailleurs.

---

## 4. Génération PDF (Flutter)

Package `pdf` + `printing`. La lettre est produite **côté app** (pas de donnée perso envoyée à un serveur de plus que nécessaire), puis stockée chiffrée et référencée dans `generated_letters` (doc 02).

```dart
import 'package:pdf/widgets.dart' as pw;

Future<Uint8List> buildResiliationPdf(LetterData d) async {
  final doc = pw.Document();
  final body = renderTemplate(d.templateKey, d.toMap()); // remplace {{...}}
  doc.addPage(
    pw.Page(
      margin: const pw.EdgeInsets.all(40),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [ pw.Text(body, style: const pw.TextStyle(fontSize: 11, lineSpacing: 4)) ],
      ),
    ),
  );
  return doc.save();
}
```

```dart
// renderTemplate : substitution simple et sûre
String renderTemplate(String key, Map<String, String> vars) {
  var t = templates[key]!;                  // les chaînes de la section 3
  vars.forEach((k, v) => t = t.replaceAll('{{$k}}', v.isEmpty ? '________' : v));
  return t;
}
```

Puis `Printing.sharePdf()` ou `Printing.layoutPdf()` pour aperçu/impression/partage. Les champs manquants apparaissent en `________` à compléter à la main.

---

## 5. Calcul de `{{effective_date}}`

```
énergie          → date demandée (≥ aujourd'hui), pas de préavis (0 j)
auto/habitation  → aujourd'hui + 1 mois (loi Hamon, 30 j)
santé            → aujourd'hui + 1 mois (infra-annuelle, 30 j)
télécom          → aujourd'hui + 10 jours (préavis Chatel) ; + frais si engagement
eau/banque/autre → aujourd'hui + 30 jours (buffer prudent ; respecter le préavis du contrat)
```

---

## 6. Garde-fous
- Ne pas proposer la résiliation Hamon/infra-annuelle si le contrat a **moins d'un an** (vérifier via la date d'effet si disponible, sinon avertir l'utilisateur). Note : `letter_templates.dart` ne vérifie pas l'ancienneté du contrat ; l'avertissement juridique est affiché dans `letter_screen.dart` (l'utilisateur reste responsable de sa situation). À renforcer plus tard (contrôle de la date d'effet).
- Toujours recommander l'**envoi en recommandé avec AR** pour les assurances (preuve de date).
- Afficher un avertissement : MyFakt fournit un **modèle**, l'utilisateur reste responsable de vérifier sa situation contractuelle. Ce n'est pas un conseil juridique.
- Tenir à jour les fondements légaux (les lois évoluent) — idéalement les stocker en base/config plutôt qu'en dur.

---

## Sources (cadre légal, consulté en juin 2026)
- [Assurance habitation, auto, santé : comment résilier ? — economie.gouv.fr](https://www.economie.gouv.fr/particuliers/gerer-mon-argent/emprunter-et-sassurer/assurance-habitation-auto-complementaire-sante-comment-resilier-son-contrat)
- [Résiliation infra-annuelle des complémentaires santé — securite-sociale.fr](https://www.securite-sociale.fr/home/dossiers/galerie-dossiers/tous-les-dossiers/la-resiliation-infra-annuelle-de.html)
- [Résilier un contrat d'électricité ou de gaz en 2026 — fournisseurs-electricite.com](https://www.fournisseurs-electricite.com/contrat-electricite-gaz/abonnement/resilier)
- [Loi Chatel : résiliation forfait mobile / box — lesmobiles.com](https://www.lesmobiles.com/dossier/loi-chatel-resilier-votre-forfait-de-telephone-avant-la-date-de-fin-d-engagement)
- [Résiliation assurance loi Hamon, mode d'emploi — La Banque Postale](https://www.labanquepostale.fr/particulier/footer/list-actu-reglementaires/actus/hamon.html)
