impl healthz -> str {
    return "ok";
}

impl submit(name: str, score: int) -> int {
    shown = name.strip()[:24];
    kept = max(0, min(score, 1000000000));
    found = [root --> [?:Best]];
    if not found {
        root ++> Best(name=shown, score=kept);
        return kept;
    }
    b = found[0];
    b.name = shown;
    b.score = max(b.score, kept);
    return b.score;
}

impl board -> list[Row] {
    rows: list[Row] = [];
    for r in allroots() {
        for b in [r --> [?:Best]] {
            rows.append(Row(name=b.name, score=b.score));
        }
    }
    return sorted(rows, key=lambda (x: Row) -> int { return -x.score; })[:10];
}
