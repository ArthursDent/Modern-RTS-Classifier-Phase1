"""Conservative local request budget, including uncertain failed requests."""
from decimal import Decimal
import json
from pathlib import Path
import threading
import time


def replace_with_retry(source, target):
    """Windows (OneDrive sync, antivirus) can briefly lock the target: retry before failing a paid request."""
    for attempt in range(8):
        try:
            source.replace(target)
            return
        except PermissionError:
            if attempt == 7:
                raise
            time.sleep(0.05 * 2 ** attempt)


class BudgetLimit(Exception):
    pass


class RequestBudget:
    def __init__(self, dollars=None, calls=None, ledger=None):
        self.limit = Decimal(str(dollars)) if dollars is not None else None
        if self.limit is not None and (not self.limit.is_finite() or self.limit <= 0):
            raise ValueError("Budget must be positive and finite")
        self.max_calls = calls
        if calls is not None and calls < 1:
            raise ValueError("Request limit must be positive")
        self.charged = Decimal(0)
        self.attempts = 0
        self.stopped = ""
        self.lock = threading.Lock()
        self.ledger = Path(ledger) if ledger else None
        if self.ledger and self.ledger.exists():
            saved = json.loads(self.ledger.read_text(encoding="utf-8"))
            if saved["limit"] != (str(self.limit) if self.limit is not None else None) or saved["max_calls"] != calls:
                raise ValueError("Budget ledger limits differ; refusing to reset an existing run")
            self.charged = Decimal(saved["charged"])
            self.attempts = saved["attempts"]
            self.stopped = saved["stopped"]

    def _save(self):
        if self.ledger:
            self.ledger.parent.mkdir(parents=True, exist_ok=True)
            pending = self.ledger.with_suffix(".tmp")
            pending.write_text(json.dumps({"limit": str(self.limit) if self.limit is not None else None,
                "max_calls": self.max_calls, "charged": str(self.charged),
                "attempts": self.attempts, "stopped": self.stopped}), encoding="utf-8")
            replace_with_retry(pending, self.ledger)

    def reserve(self, amount):
        amount = Decimal(str(amount))
        if not amount.is_finite() or amount < 0:
            raise ValueError("Invalid request reservation")
        with self.lock:
            if not self.stopped:
                if self.max_calls is not None and self.attempts >= self.max_calls:
                    self.stopped = "request count reached"
                elif self.limit is not None and self.charged + amount > self.limit:
                    self.stopped = "not enough remaining budget for the next bounded request"
            if self.stopped:
                self._save()
                raise BudgetLimit("budget limit: " + self.stopped)
            self.attempts += 1
            self.charged += amount
            # Persist BEFORE sending. Unknown outcomes keep the full reservation.
            self._save()
        return amount

    def settle(self, held, reported):
        try:
            actual = Decimal(str(reported))
            valid = actual.is_finite() and actual >= 0
        except Exception:
            valid = False
        if not valid:
            return float(held), True
        with self.lock:
            self.charged += actual - held
            if actual > held:
                self.stopped = "provider cost exceeded conservative reservation"
            self._save()
        return float(actual), False

    def describe(self):
        with self.lock:
            return {"charged": float(self.charged), "limit": float(self.limit) if self.limit is not None else None,
                "attempts": self.attempts, "max_calls": self.max_calls, "stopped": self.stopped}
