"""
Gujarat service requests analysis (synthetic data).
Reproduces the SQL findings in pandas, exports Power BI-ready summary tables,
and saves charts to outputs/.

Run from the repo root:  python python/analysis.py
"""
from pathlib import Path
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "outputs"
OUT.mkdir(exist_ok=True)
PERIOD_START = pd.Timestamp("2026-01-05")
PERIOD_END = pd.Timestamp("2026-03-01 23:59:59")

df = pd.read_csv(ROOT / "data" / "service_requests_synthetic.csv",
                 parse_dates=["created_at_ist", "closed_at_ist"])
df["unresolved"] = df["status_at_period_end"] != "Closed"
df["week_no"] = (df["created_at_ist"] - PERIOD_START).dt.days // 7 + 1

# ---- Data quality checks (0 = passed) ----
closed = df[~df["unresolved"]]
calc_hours = (closed["closed_at_ist"] - closed["created_at_ist"]).dt.total_seconds() / 3600
checks = pd.DataFrame({
    "check": [
        "Duplicate request IDs",
        "Closed requests missing a closure date",
        "Open / in-progress requests with a closure date",
        "Closure date before creation date",
        "Resolution hours not matching timestamps",
    ],
    "exceptions": [
        int(df["request_id"].duplicated().sum()),
        int((~df["unresolved"] & df["closed_at_ist"].isna()).sum()),
        int((df["unresolved"] & df["closed_at_ist"].notna()).sum()),
        int((closed["closed_at_ist"] < closed["created_at_ist"]).sum()),
        int(((calc_hours - closed["resolution_hours"]).abs() > 0.01).sum()),
    ],
})
checks.to_csv(OUT / "data_quality_checks.csv", index=False)

# ---- Weekly volume ----
weekly = df.groupby("week_no").agg(requests=("request_id", "size"),
                                   unresolved=("unresolved", "sum")).reset_index()
weekly["change_vs_prior_week"] = weekly["requests"].diff()
weekly.to_csv(OUT / "weekly_volume.csv", index=False)

# ---- Category backlog ----
cat = df.groupby("service_category").agg(
    requests=("request_id", "size"),
    unresolved=("unresolved", "sum"),
    median_resolution_hrs=("resolution_hours", "median"),
).reset_index()
cat["unresolved_pct"] = (100 * cat["unresolved"] / cat["requests"]).round(1)
cat = cat.sort_values("unresolved", ascending=False)
cat.to_csv(OUT / "category_backlog.csv", index=False)

# ---- City comparison ----
city = df.groupby("city").agg(
    requests=("request_id", "size"),
    unresolved=("unresolved", "sum"),
    median_resolution_hrs=("resolution_hours", "median"),
).reset_index()
city["unresolved_pct"] = (100 * city["unresolved"] / city["requests"]).round(1)
city.sort_values("unresolved_pct", ascending=False).to_csv(OUT / "city_comparison.csv", index=False)

# ---- Aging of unresolved requests ----
open_df = df[df["unresolved"]].copy()
open_df["age_days"] = (PERIOD_END - open_df["created_at_ist"]).dt.days
aging = open_df.groupby("service_category").agg(
    unresolved=("request_id", "size"),
    older_than_14_days=("age_days", lambda s: int((s > 14).sum())),
    median_age_days=("age_days", "median"),
).reset_index().sort_values("older_than_14_days", ascending=False)
aging.to_csv(OUT / "backlog_aging.csv", index=False)

# ---- Headline metrics ----
pct_72h = 100 * (closed["resolution_hours"] <= 72).mean()
print(f"Requests: {len(df):,}  |  Unresolved at period end: {df['unresolved'].sum()} "
      f"({100 * df['unresolved'].mean():.1f}%)")
print(f"Median resolution (closed): {closed['resolution_hours'].median():.1f} hrs  |  "
      f"Closed within 72 hrs: {pct_72h:.1f}%")
print(f"Unresolved older than 14 days: {(open_df['age_days'] > 14).sum()}")
print("\nData quality checks:\n", checks.to_string(index=False))
print("\nCategory backlog:\n", cat.to_string(index=False))

# ---- Charts ----
fig, ax = plt.subplots(figsize=(8, 4))
c = cat.sort_values("unresolved")
ax.barh(c["service_category"], c["unresolved"], color="#1F3A5F")
ax.set_title("Unresolved requests at period end, by category")
ax.set_xlabel("Unresolved requests")
for side in ("top", "right"):
    ax.spines[side].set_visible(False)
fig.tight_layout()
fig.savefig(OUT / "backlog_by_category.png", dpi=150)

fig, ax = plt.subplots(figsize=(8, 4))
ax.plot(weekly["week_no"], weekly["requests"], marker="o", color="#1F3A5F")
ax.set_title("Weekly service request volume")
ax.set_xlabel("Week of period")
ax.set_ylabel("Requests created")
ax.set_xticks(weekly["week_no"])
for side in ("top", "right"):
    ax.spines[side].set_visible(False)
fig.tight_layout()
fig.savefig(OUT / "weekly_volume.png", dpi=150)
