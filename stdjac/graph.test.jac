import from common.contract { Secret }

node Item {
    has name: str,
        share: float = 0.0;
}

node Bag {
    has parts: list[int] = [];
}

edge Holds: Node --> Node {
    has weight: int = 0;
}

obj Memory(Store) {
    has held: dict[str, Row] = {},
        at: int = 0;

    def open(host: dyn Host) {}

    def kept_as -> str {
        return "memory";
    }

    def types -> dict[str, int] {
        return {};
    }

    def shapes -> dict[str, str] {
        return {};
    }

    def of_type(type_name: str) -> list[Row] {
        return [];
    }

    def rows(ids: list[str]) -> list[Row] {
        return [self.held[i] for i in ids if i in self.held];
    }

    def edges(id: str) -> list[Row] {
        return [r for r in self.held.values() if r.kind == "e" and (r.src == id or r.dst == id)];
    }

    def mark -> int {
        return self.at;
    }

    def since(mark: int) -> Changed | None {
        return Changed();
    }

    def write(w: Writing) -> int {
        for r in w.rows {
            self.held[r.id] = r;
        }
        for r in w.gone {
            del self.held[r.id];
        }
        self.at += 1;
        return self.at;
    }

    def every -> Iterator[Row] {
        for r in self.held.values() {
            yield r;
        }
    }

    def root_of(user: str) -> str {
        return "";
    }

    def roots -> list[str] {
        return [];
    }

    def shared_root -> str {
        return "";
    }
}

obj Counting(StoreCodec) {
    has read: int = 0;

    def node_data(n: Node) -> dict[str, any] {
        self.read += 1;
        return super.node_data(n);
    }
}

obj Nowhere(Host) {
    def data_dir -> str {
        return "";
    }

    def upgraded(what: str) {}

    def secret(s: Secret) -> str {
        return "";
    }
}

glob memory: Memory = Memory(),
     counting: Counting = Counting();

def opened {
    if _store is None {
        keep_node[Item]("Item");
        keep_node[Bag]("Bag");
        keep_edge[Holds]("Holds");
        graph_open(memory, counting, Nowhere());
    }
}

def compared -> int {
    was = counting.read;
    write_changes();
    return counting.read - was;
}

def add(name: str) -> str {
    opened();
    x = Item(name=name);
    root.shared ++> x;
    return jid(x);
}

def link(source: str, target: str) -> Holds {
    e = Holds(weight=1);
    (jobj(source) as Item) +>:e:+> (jobj(target) as Item);
    return e;
}

def share(n: Node, value: float) {
    for x in [n -->][?:Item] {
        x.share = value;
    }
}

def write_twice {
    write_changes();
    write_changes();
}

def kept(id: str, field: str) -> any {
    write_changes();
    return json.loads(memory.held[id].data)[field];
}

test "a saved node that nothing holds is not compared again" {
    for i in range(50) {
        add(f"item {i}");
    }
    write_twice();
    assert compared() <= 1;
}

test "a node the program holds, or finds by its id, is written when it changes" {
    (held, named) = (add("held"), add("named"));
    x = jobj(held) as Item;
    write_twice();
    x.share = 0.5;
    (jobj(named) as Item).share = 0.25;
    assert kept(held, "share") == 0.5;
    assert kept(named, "share") == 0.25;
}

test "an edge the program holds is written when it changes, and so is the node it leads to" {
    (a, b) = (add("a"), add("b"));
    write_twice();
    e = link(a, b);
    write_changes();
    e.weight = 7;
    assert kept(jid(e), "weight") == 7;
    write_twice();
    for x in [e -->][?:Item] {
        x.share = 0.5;
    }
    assert kept(b, "share") == 0.5;
}

test "a node reached from one held is written when it changes, after an edge into the held one is "
    "cut" {
    (a, b, c) = (add("a"), add("b"), add("c"));
    link(a, b);
    link(b, c);
    middle = jobj(b) as Item;
    write_twice();
    (jobj(a) as Item) del --> (jobj(b) as Item);
    write_changes();
    share(middle, 0.5);
    assert kept(c, "share") == 0.5;
}

test "a node reached from one that is not kept is written when it changes" {
    b = add("b");
    write_twice();
    loose = Item(name="loose");
    loose +>:Holds():+> (jobj(b) as Item);
    write_twice();
    share(loose, 0.5);
    assert kept(b, "share") == 0.5;
}

test "an edge made by the call that removed another is written" {
    (a, b, c) = (add("a"), add("b"), add("c"));
    link(a, b);
    write_twice();
    (jobj(a) as Item) del --> (jobj(b) as Item);
    link(a, c);
    write_changes();
    assert [r.dst for r in memory.held.values() if r.kind == "e" and r.src == a] == [c];
}

test "a list taken from a node is written when it changes, the node let go" {
    opened();
    bag = Bag();
    nid = jid(bag);
    root.shared ++> bag;
    parts = bag.parts;
    bag = Bag();
    write_twice();
    parts.append(3);
    assert kept(nid, "parts") == [3];
}
