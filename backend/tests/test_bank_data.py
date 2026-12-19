from datetime import date, datetime
from decimal import Decimal

from app.bank_data import Account, Txn, compute_abb, data_period, parse_setu_accounts


def txn(day: str, kind: str, amount: int, balance: int | None) -> Txn:
    return Txn(
        at=datetime.fromisoformat(f"{day}T10:00:00"), type=kind, amount=Decimal(amount),
        balance=None if balance is None else Decimal(balance),
    )


def test_abb_carries_balance_forward_between_transactions():
    # 1-10 Jan: opening 1,000 (before a 500 credit on the 1st), 1,500 to the 5th, 500 from the 6th.
    acc = Account("XX1", "B", transactions=[txn("2026-01-01", "CREDIT", 500, 1500), txn("2026-01-06", "DEBIT", 1000, 500)])
    result = compute_abb([acc], date(2026, 1, 1), date(2026, 1, 10))
    assert result.abb == (1500 * 5 + 500 * 5) / 10
    assert result.monthly == [{"month": "2026-01", "abb": 1000, "credits": 500}]


def test_abb_uses_opening_balance_before_first_transaction_and_sums_accounts():
    a = Account("XX1", "B", transactions=[txn("2026-01-03", "CREDIT", 1000, 3000)])  # 2,000 on the 1st and 2nd
    b = Account("XX2", "C", current_balance=Decimal(500))  # no transactions: flat balance
    result = compute_abb([a, b], date(2026, 1, 1), date(2026, 1, 4))
    assert result.abb == round((2500 * 2 + 3500 * 2) / 4)


def test_abb_rebuilds_missing_running_balance_from_current_balance():
    acc = Account("XX1", "B", current_balance=Decimal(800),
                  transactions=[txn("2026-01-02", "CREDIT", 300, None), txn("2026-01-03", "DEBIT", 100, None)])
    result = compute_abb([acc], date(2026, 1, 1), date(2026, 1, 3))
    assert result.abb == round((600 + 900 + 800) / 3)


def test_abb_monthly_breakdown_and_no_data():
    acc = Account("XX1", "B", transactions=[txn("2026-01-31", "CREDIT", 100, 100), txn("2026-02-01", "CREDIT", 100, 200)])
    result = compute_abb([acc], date(2026, 1, 30), date(2026, 2, 2))
    assert [m["month"] for m in result.monthly] == ["2026-01", "2026-02"]
    assert compute_abb([Account("XX1", "B")], date(2026, 1, 1), date(2026, 1, 2)) is None


def test_data_period_is_last_full_months():
    assert data_period(date(2026, 11, 16)) == (date(2026, 5, 1), date(2026, 10, 31))


def test_parse_setu_session():
    data = {"status": "PARTIAL", "fips": [
        {"fipID": "Setu-FIP", "accounts": [{"maskedAccNumber": "XXXXXX4373", "data": {"account": {
            "maskedAccNumber": "XXXXXX4373",
            "summary": {"currentBalance": "101666.33"},
            "transactions": {"transaction": [
                {"amount": "33834.65", "currentBalance": "489971.1", "type": "CREDIT",
                 "transactionTimestamp": "2020-05-08T11:05:29+00:00"},
            ]},
        }}}]},
        {"fipID": "ACME-FIP", "accounts": [{"maskedAccNumber": "XXXXXX4373", "FIstatus": "FAILED", "data": None}]},
    ]}
    [acc] = parse_setu_accounts(data)
    assert (acc.masked, acc.bank, acc.current_balance) == ("XXXXXX4373", "Setu-FIP", Decimal("101666.33"))
    assert acc.transactions[0].amount == Decimal("33834.65") and acc.transactions[0].type == "CREDIT"
