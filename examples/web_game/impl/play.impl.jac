impl World.advance(left: bool, right: bool, dt: float) {
    if self.over {
        return;
    }
    self.t += dt;
    step = (1.0 if right else 0.0) - (1.0 if left else 0.0);
    self.x = max(0.0, min(float(self.width - self.size), self.x + step * 220.0 * dt));
    self.gap -= dt;
    if self.gap <= 0.0 {
        self.gap = 0.6;
        self.blocks.append(
            Block(x=float(self.roll() % (self.width - self.size)), y=-float(self.size))
        );
    }
    fall = 120.0 + self.t * 6.0;
    kept: list[Block] = [];
    for b in self.blocks {
        b.y += fall * dt;
        if b.y > float(self.height) {
            self.score += 1;
            continue;
        }
        low = float(self.height - self.size);
        if b.y + float(self.size) > low
            and b.x < self.x + float(self.size)
            and self.x < b.x + float(self.size)
        {
            self.over = True;
        }
        kept.append(b);
    }
    self.blocks = kept;
}

impl World.roll -> int {
    self.seed = (self.seed * 48271) % 2147483647;
    return self.seed;
}

impl fresh(seed: int) -> World {
    return World(seed=seed % 2147483646 + 1);
}
