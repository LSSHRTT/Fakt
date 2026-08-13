#!/usr/bin/env python3
"""Tests du harnais d'évaluation (KPI #1). Exécuter : python3 test_evaluate.py"""
import unittest

from evaluate import (
    amounts_match,
    evaluate,
    get,
    norm_provider,
    pct,
    values_equal,
)


class TestHelpers(unittest.TestCase):
    def test_amounts_match(self):
        self.assertTrue(amounts_match(None, None, 0.01))
        self.assertFalse(amounts_match(100, None, 0.01))
        self.assertFalse(amounts_match(None, 100, 0.01))
        self.assertTrue(amounts_match(100, 100.005, 0.01))
        self.assertFalse(amounts_match(100, 101, 0.01))

    def test_values_equal(self):
        self.assertTrue(values_equal(542, 542))
        self.assertTrue(values_equal("Tarif Bleu", "tarif bleu"))  # casefold
        self.assertTrue(values_equal(None, None))
        self.assertFalse(values_equal("a", "b"))
        self.assertFalse(values_equal(None, "x"))
        self.assertTrue(values_equal(100, 100.05))  # tol = max(0.01, 0.1)

    def test_get(self):
        d = {"billing": {"x": 1}}
        self.assertEqual(get(d, "billing.x"), 1)
        self.assertIsNone(get(d, "billing.y"))
        self.assertIsNone(get(d, "a.b.c"))
        self.assertEqual(get(d, "missing", "def"), "def")

    def test_norm_provider(self):
        self.assertEqual(norm_provider("  EDF "), "edf")
        self.assertEqual(norm_provider(None), "")

    def test_pct(self):
        self.assertEqual(pct(1, 2), 50.0)
        self.assertEqual(pct(1, 0), 0.0)


class TestEvaluate(unittest.TestCase):
    def setUp(self):
        self.golden = {"cases": [
            {"id": "a", "expected": {"category": "electricite", "provider_name": "EDF",
                                     "total_amount_incl_tax": 100.0,
                                     "period_start": "2026-01-01", "period_end": "2026-01-31"}},
            {"id": "b", "expected": {"category": "telecom_mobile", "provider_name": "Orange",
                                     "total_amount_incl_tax": 20.0}},
            {"id": "c", "expected": {"category": "gaz", "provider_name": "Engie",
                                     "total_amount_incl_tax": 50.0}},  # prédiction manquante
        ]}
        self.preds = {
            "a": {"category": "electricite", "provider": {"name": "edf"},
                  "billing": {"total_amount_incl_tax": 100.005,
                              "period_start": "2026-01-01", "period_end": "2026-01-31"},
                  "confidence": {"total_amount": 0.9}},
            "b": {"category": "telecom_internet", "provider": {"name": "Bouygues"},
                  "billing": {"total_amount_incl_tax": 25.0},
                  "confidence": {"total_amount": 0.4}},  # mauvais montant + faible confiance
        }

    def test_totals(self):
        _, t, by_cat = evaluate(self.golden, self.preds, amount_tol=0.01, review_threshold=0.6)
        self.assertEqual(t["n"], 3)
        self.assertEqual(t["amount_evaluable"], 2)   # a, b (c manquante)
        self.assertEqual(t["amount_ok"], 1)          # a seule (b faux, c manquante)
        self.assertEqual(t["provider_ok"], 1)        # a (edf==EDF)
        self.assertEqual(t["category_ok"], 1)        # a
        self.assertEqual(t["period_evaluable"], 1)   # a a une période attendue
        self.assertEqual(t["period_ok"], 1)
        self.assertEqual(t["needs_review"], 1)       # b (conf 0.4 < 0.6)
        self.assertEqual(t["missing_pred"], 1)       # c

    def test_by_category(self):
        _, _, by_cat = evaluate(self.golden, self.preds, amount_tol=0.01, review_threshold=0.6)
        self.assertEqual(by_cat["electricite"]["amount_ok"], 1)
        self.assertEqual(by_cat["telecom_mobile"]["amount_ok"], 0)
        self.assertEqual(by_cat["gaz"]["amount_evaluable"], 0)  # prédiction manquante


if __name__ == "__main__":
    unittest.main()
