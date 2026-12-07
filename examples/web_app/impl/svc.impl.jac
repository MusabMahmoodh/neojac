impl healthz -> str {
    return "ok";
}

impl my_count -> int {
    found = [root --> [?:Counter]];
    return found[0].n if found else 0;
}

impl bump -> int {
    c = counter();
    c.n += 1;
    return c.n;
}

impl counter -> Counter {
    found = [root --> [?:Counter]];
    if found {
        return found[0];
    }
    c = Counter();
    root ++> c;
    return c;
}
