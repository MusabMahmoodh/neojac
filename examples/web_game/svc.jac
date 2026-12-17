"""The server: each player's best score, and the board of the best ten that the page reads."""

import from stdjac { allroots }

node Best {
    has name: str,
        score: int;
}

obj Row {
    has name: str,
        score: int;
}

@restspec(method=HTTPMethod.GET, path="/healthz", envelope=False)
def:pub healthz -> str;

def:prot submit(name: str, score: int) -> int;

def:pub board -> list[Row];
