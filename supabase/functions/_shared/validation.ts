// Validation métier de l'extraction (docs/01_moteur_extraction.md §4).
// Pur, sans dépendance -> testable (voir validation.test.ts).
// Importé par functions/extract-bill/index.ts.

export interface BillForValidation {
  billing: {
    total_amount_incl_tax?: number | null;
    total_amount_excl_tax?: number | null;
    vat_amount?: number | null;
    period_start?: string | null;
    period_end?: string | null;
  };
  confidence: { overall: number; total_amount: number };
}

export interface ValidationResult {
  status: "extracted" | "needs_review";
  notes: string[];
}

/**
 * Applique les garde-fous métier et décide si la facture est exploitable
 * ou doit passer en correction manuelle (needs_review).
 * NB : peut neutraliser une période incohérente (mutation de l'objet billing).
 */
export function businessValidate(b: BillForValidation): ValidationResult {
  const notes: string[] = [];
  const bl = b.billing;

  if (bl.total_amount_incl_tax != null && bl.total_amount_excl_tax != null && bl.vat_amount != null) {
    if (Math.abs(bl.total_amount_incl_tax - (bl.total_amount_excl_tax + bl.vat_amount)) > 0.05) {
      notes.push("vat_mismatch");
    }
  }

  if (bl.period_start && bl.period_end && bl.period_end < bl.period_start) {
    notes.push("bad_period");
    bl.period_start = null;
    bl.period_end = null;
  }

  if (bl.total_amount_incl_tax != null && (bl.total_amount_incl_tax <= 0 || bl.total_amount_incl_tax > 100_000)) {
    notes.push("amount_outlier");
  }

  const needsReview = b.confidence.total_amount < 0.6
    || b.confidence.overall < 0.5
    || notes.includes("amount_outlier");

  return { status: needsReview ? "needs_review" : "extracted", notes };
}
