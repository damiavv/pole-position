# Fantasy Mode rules (Feature 2): prices, scoring, predicted points and the suggested team.
# Plain functions without database access, so they are easy to test.
from itertools import combinations
import math

BUDGET = 100.0          # $M for 5 drivers + 1 constructor
TEAM_DRIVERS = 5
MIN_PRICE = 5.0         # $M, a driver or team with no points
MAX_PRICE = 30.0        # $M, the championship leader

# Points for the finishing position (same as the real Grand Prix points, top 10)
FINISH_POINTS = {1: 25, 2: 18, 3: 15, 4: 12, 5: 10, 6: 8, 7: 6, 8: 4, 9: 2, 10: 1}

RULES = {
    "budget": BUDGET,
    "team_drivers": TEAM_DRIVERS,
    "min_price": MIN_PRICE,
    "max_price": MAX_PRICE,
    "finish_points": FINISH_POINTS,
    "team_rule": (
        "You keep one team through the season. Each race starts with the team from your last saved race before it, "
        "and you can change as many picks as you like for free before saving. Prices change from race to race, so "
        "sometimes you have to swap someone to get back under the budget."
    ),
    "price_rule": (
        f"Prices are fixed for each race and based on championship points before that race: "
        f"${MIN_PRICE:g}M for no points, up to ${MAX_PRICE:g}M for the leader (rounded to $0.5M). "
        f"Before the first race of a season, last season's points are used."
    ),
    "scoring_rule": (
        "After the race each driver scores points for the finishing position (25, 18, 15, 12, 10, 8, 6, 4, 2, 1 "
        "for P1 to P10) plus 1 point for every place gained from the starting grid. Lost places cost nothing. "
        "A driver who does not start scores 0. Your constructor scores the total of both of its drivers."
    ),
    "lock_rule": (
        "Picks lock when the race starts. Replay races (races that already happened) lock as soon as you save "
        "your team; their results stay hidden until then."
    ),
    "prediction_rule": (
        "Predicted points come from our prediction models: drivers are put in order of their predicted chances "
        "and each gets the points for that place. Before qualifying the qualifying model is used and places "
        "gained are not counted. Predictions are estimates, not guarantees."
    ),
}


def price_for(points: float, leader_points: float) -> float:
    """Price in $M from championship points, relative to the leader, rounded to $0.5M."""
    if not leader_points or leader_points <= 0 or not points or points <= 0:
        return MIN_PRICE
    raw = MIN_PRICE + (MAX_PRICE - MIN_PRICE) * min(points / leader_points, 1.0)
    return math.floor(raw * 2 + 0.5) / 2


def driver_score(finish, grid, field_size):
    """Fantasy points of one driver in a real race. finish None = did not start.
    grid 0 (pit-lane start) counts as the back of the grid."""
    if finish is None:
        return {"finish_points": 0, "places_gained": 0, "points": 0}
    finish = int(finish)
    if grid is None:
        gained = 0
    else:
        start = field_size if int(grid) == 0 else int(grid)
        gained = max(0, start - finish)
    fp = FINISH_POINTS.get(finish, 0)
    return {"finish_points": fp, "places_gained": gained, "points": fp + gained}


def predicted_score(place: int, grid=None):
    """Predicted fantasy points for a predicted finishing place (and the known grid, if any)."""
    gained = 0 if grid is None else max(0, int(grid) - place)
    return FINISH_POINTS.get(place, 0) + gained


def form_words(recent_avg_finish):
    if recent_avg_finish is None:
        return "no races yet this season"
    if recent_avg_finish <= 3:
        return "strong recent form"
    if recent_avg_finish <= 6:
        return "good recent form"
    if recent_avg_finish > 10:
        return "weak recent form"
    return "mid-field recent form"


def _sentence(parts):
    s = ", ".join(p for p in parts if p)
    return f"{s[0].upper()}{s[1:]}." if s else ""


def reason_after_qualifying(inputs: dict) -> str:
    """One plain-words line, same wording as the app's prediction insights."""
    q, g = inputs.get("qualifying_position"), inputs.get("grid_position")
    parts = []
    if q is not None:
        parts.append(f"Qualified P{q}")
    if g is not None and g != q:
        parts.append(f"starts P{g}")
    parts.append(form_words(inputs.get("recent_avg_finish")))
    if inputs.get("previous_finish") == 1:
        parts.append("won the last race")
    return _sentence(parts)


def reason_before_qualifying(inputs: dict) -> str:
    q = inputs.get("recent_avg_quali")
    parts = [f"Recent qualifying around P{round(q)}" if q is not None else "no qualifying yet this season"]
    parts.append(form_words(inputs.get("recent_avg_finish")))
    if inputs.get("previous_finish") == 1:
        parts.append("won the last race")
    return _sentence(parts)


def suggest_team(drivers, constructors, budget=BUDGET, size=TEAM_DRIVERS):
    """Best predicted team within the budget.
    drivers: [{"driver", "price", "predicted_points"}]; constructors: [{"team", "price", "predicted_points"}].
    Returns {"drivers": [codes], "constructor": team, "cost", "predicted_points"} or None."""
    combos = []
    for c in combinations(drivers, size):
        combos.append((
            sum(d["predicted_points"] for d in c),
            sum(d["price"] for d in c),
            sorted(d["driver"] for d in c),
        ))
    # Highest points first; cheaper first on a tie; then by codes so the result is always the same
    combos.sort(key=lambda x: (-x[0], x[1], x[2]))
    best = None
    for con in constructors:
        left = budget - con["price"]
        for pts, cost, codes in combos:
            if cost <= left + 1e-9:
                total = pts + con["predicted_points"]
                key = (-total, cost + con["price"], codes, con["team"])
                if best is None or key < best[0]:
                    best = (key, codes, con, cost)
                break
    if best is None:
        return None
    key, codes, con, cost = best
    return {
        "drivers": codes,
        "constructor": con["team"],
        "cost": round(cost + con["price"], 1),
        "predicted_points": -key[0],
    }
