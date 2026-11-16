"""Provider pinning for comparisons. No network calls or real credentials."""
import importlib.util
import os
from pathlib import Path
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "commander_helper", Path(__file__).resolve().parents[1] / "tools/commander_helper/helper.py")
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)


class ProviderSelection(unittest.TestCase):
    def test_pinned_openrouter_does_not_fall_back_to_anthropic(self):
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "openrouter",
                                   "OPENROUTER_API_KEY": "fake", "ANTHROPIC_API_KEY": "fake"}, clear=True):
            commander = helper.Commander()
            self.assertEqual([b.name for b in commander.backends], ["openrouter"])
            with patch.object(commander.backends[0], "ask", side_effect=helper.CreditsExhausted("empty")):
                with self.assertRaises(helper.ProviderError):
                    commander._ask("system", "user")

    def test_pinned_anthropic_ignores_openrouter_key(self):
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "anthropic",
                                   "OPENROUTER_API_KEY": "fake", "ANTHROPIC_API_KEY": "fake"}, clear=True):
            self.assertEqual(helper.Commander().backends, ["anthropic"])

    def test_missing_selected_key_does_not_use_other_provider(self):
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "openrouter", "ANTHROPIC_API_KEY": "fake"}, clear=True):
            with self.assertRaises(helper.ProviderError):
                helper.Commander().backend()

    def test_mock_ignores_real_provider_keys(self):
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "mock",
                                   "OPENROUTER_API_KEY": "fake", "ANTHROPIC_API_KEY": "fake"}, clear=True):
            self.assertEqual(helper.Commander().backend().name, "mock")


if __name__ == "__main__":
    unittest.main()
