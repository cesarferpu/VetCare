"""Offline tests: input validation and GUI routing with a simulated DB adapter.
Run from 10_app: python -m unittest -v test_app
GUI tests require a graphical desktop. They do not connect to PostgreSQL.
"""
import unittest
from decimal import Decimal
from unittest.mock import patch
import tkinter as tk
from tkinter import ttk

import app
from screens import SCREENS, positive_id, amount, scheduled_time, required
from db import ROLES


class ValidationTests(unittest.TestCase):
    def test_ids(self):
        self.assertEqual(positive_id("3"), 3)
        for value in ("", "0", "-3", "x"):
            with self.assertRaises(ValueError):
                positive_id(value)

    def test_amounts(self):
        self.assertEqual(amount("10.50"), Decimal("10.50"))
        for value in ("0", "-1", "abc", "NaN", "Infinity", "0.001"):
            with self.assertRaises(ValueError):
                amount(value)

    def test_datetime(self):
        self.assertIsNotNone(scheduled_time("2027-01-08 10:00+00:00").tzinfo)
        with self.assertRaises(ValueError):
            scheduled_time("2027-01-08 10:00")

    def test_required(self):
        self.assertEqual(required(" Demo "), "Demo")
        with self.assertRaises(ValueError):
            required(" ")

    def test_action_parameters(self):
        for screens in SCREENS.values():
            for screen in screens.values():
                for _, statement, fields, index in screen.get("actions", []):
                    self.assertEqual(statement.count("%s"), len(fields))
                    self.assertIn("RETURNING", statement)
                    if index is not None:
                        self.assertLess(index, len(fields))


class InterfaceTests(unittest.TestCase):
    def setUp(self):
        self.calls = []
        def fake_query(profile, statement, params=()):
            self.calls.append((profile, statement, params))
            if "RETURNING" in statement:
                return ROLES[profile], [(42,)]
            return ROLES[profile], [(1, "Demo", "Test", "Example", "Test")]
        self.mock = patch("app.run_query", side_effect=fake_query)
        self.mock.start()
        self.addCleanup(self.mock.stop)
        try:
            self.gui = app.VetCare()
        except tk.TclError as error:
            self.skipTest(f"Graphical desktop unavailable: {error}")
        self.addCleanup(self.gui.destroy)
        self.gui.withdraw()

    def test_all_screens_and_roles(self):
        for profile, screens in SCREENS.items():
            self.gui.profile.set(profile)
            self.gui.change_profile()
            for screen, config in screens.items():
                self.gui.screen.set(screen)
                self.gui.change_screen()
                self.assertEqual(self.calls[-1], (profile, config["query"], ()))
                self.assertIn(ROLES[profile], self.gui.role_status.get())
                self.assertEqual(len(self.gui.table.get_children()), 1)

    def test_search_is_bound(self):
        value = "x' OR '1'='1' --"
        self.gui.search.set(value)
        self.gui.refresh()
        _, statement, params = self.calls[-1]
        self.assertNotIn(value, statement)
        self.assertEqual(params, (f"%{value}%",))

    def test_write_payment(self):
        self.gui.profile.set("Accountant")
        self.gui.change_profile()
        self.gui.table.selection_set(self.gui.table.get_children()[0])
        self.gui.open_form(SCREENS["Accountant"]["Invoice balances"]["actions"][0])
        window = next(w for w in self.gui.winfo_children() if isinstance(w, tk.Toplevel))
        form = window.winfo_children()[0]
        entries = [w for w in form.winfo_children() if isinstance(w, ttk.Entry) and not isinstance(w, ttk.Combobox)]
        self.assertEqual(entries[0].get(), "1")
        entries[1].insert(0, "10.00")
        buttons = [w for child in form.winfo_children() for w in child.winfo_children() if isinstance(w, ttk.Button)]
        with patch("app.messagebox.askyesno", return_value=True), patch("app.messagebox.showinfo") as info:
            next(w for w in buttons if w.cget("text") == "Save").invoke()
            info.assert_called_once()
        writes = [call for call in self.calls if "RETURNING" in call[1]]
        self.assertEqual(len(writes), 1)
        self.assertEqual(writes[0][0], "Accountant")
        self.assertEqual(writes[0][2], (1, Decimal("10.00"), "CASH"))


if __name__ == "__main__":
    unittest.main()
