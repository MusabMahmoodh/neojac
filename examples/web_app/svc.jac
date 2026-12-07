node Counter {
    has n: int = 0;
}

@restspec(method=HTTPMethod.GET, path="/healthz", envelope=False)
def:pub healthz -> str;

def:prot my_count -> int;

def:prot bump -> int;

def counter -> Counter;
