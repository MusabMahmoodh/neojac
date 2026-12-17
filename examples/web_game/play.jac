"""The game's rules: the world of falling blocks and the player, and how one step of play changes it."""

obj Block {
    has x: float,
        y: float;
}

obj World {
    has seed: int,
        width: int = 300,
        height: int = 400,
        size: int = 20,
        x: float = 140.0,
        blocks: list[Block] = [],
        gap: float = 0.0,
        t: float = 0.0,
        score: int = 0,
        over: bool = False;

    def advance(left: bool, right: bool, dt: float);
    def roll -> int;
}

def fresh(seed: int) -> World;
