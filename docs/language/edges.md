---
description: Edge archetypes: declaring an edge type with its endpoints and fields, reading its fields and its ends, edges in both directions, deleting one, and the default edge.
keywords: edge, GenericEdge, endpoints, edge ability, source, edge target, incoming edge
---
# Edges

An edge is a directed link from one node (its source) to another (its
destination). Every edge is an object of an edge type. `edge` declares one,
with the node types it joins and any fields it carries. Edges made without
naming a type are of the built-in type `GenericEdge`.

Edges are made by the connect operators ([Connecting nodes](connecting.md)) and
read with edge references ([Edge references](edge-references.md)).

## Declaring an edge

`edge Name: A --> B { ... }` declares an edge type that leads from a node of
type `A` to one of type `B`. Each is a node type or a union of node types
(`City | Town`).

- The endpoints are required (E2086). An edge type that extends another states
  its endpoints again: `edge Highway(Road): City --> City {}`.
- The body holds `has` fields, `def` methods and `can` abilities, as a node's
  does.

```jac
node Author {
    has name: str;
}

node Book {
    has title: str;
}

edge Wrote: Author --> Book {
    has year: int = 0;
}

with entry {
    ann = Author(name="Ann");
    bo = Author(name="Bo");
    first = ann +>:Wrote(year=1999):+> Book(title="First");
    ann +>:Wrote(year=2004):+> Book(title="Second");
    bo +>:Wrote(year=2001):+> first;
    print([b.title for b in [ann ->:Wrote:->]]);
    print([a.name for a in [first <-:Wrote:<-]]);
    print([e.year for e in [edge first <-:Wrote:<-]]);
    e = [edge ann ->:Wrote:-> first][0];
    print([e <--][0].name, "wrote", [e -->][0].title, "in", e.year);
    e.year = 1998;
    print([edge ann ->:Wrote:->][0]);
    del e;
    print(len([ann ->:Wrote:->]), len([first <-:Wrote:<-]));
}
```

```output
['First', 'Second']
['Ann', 'Bo']
[1999, 2001]
Ann wrote First in 1999
Wrote(year=1998)
1 1
```

## Fields on edges

An edge's fields are set when it is made, in the connect operator:
`a +>:Wrote(year=2004):+> b` or `a +>:Wrote:year=2004:+> b`. They are read and
written through the edge object, which an edges-only reference returns:
`[edge a ->:Wrote:->]` the edges out of `a`, `[edge b <-:Wrote:<-]` the edges
into `b`, and `[edge a ->:Wrote:-> b]` those from `a` to `b`
([Edge references](edge-references.md)).

An edge is an object like any other: it prints as its type and fields, has
methods, has an id (`jid(e)`, see [Nodes](nodes.md)), and compares by identity.
`del e;` removes it, and `a del ->:Wrote:-> b` removes the `Wrote` edges from
`a` to `b` ([Connecting nodes](connecting.md#deleting-a-node-or-an-edge)).

## An edge's ends

An edge has no `source` or `target` field (E1030). An edge reference whose
source is the edge gives its ends:

| Reference | Value |
|---|---|
| `[e <--][0]` | The source |
| `[e -->][0]` | The destination |
| `[e <-->]` | A list holding the destination, then the source |

Each end has the type of the corresponding endpoint, or `Node` when that
endpoint is a union. An edge has its ends while it is connected: one made and
not yet connected, or disconnected since, has none, and each of these lists is
empty.

## What the endpoints do

The endpoints give a typed edge reference its type. With
`edge Wrote: Author --> Book {}`:

- `[a ->:Wrote:->]` is a `list[Book]`: the destinations.
- `[b <-:Wrote:<-]` is a `list[Author]`: the sources.

When an endpoint is a union, the reference in that direction is a `list[Node]`.

An edge connects only nodes of the types its endpoints name, the way it points:
`book +>:Wrote:+> ann` is E1136, for each side. A node whose class is known
only as the program runs (typed as a base node type or a union) is checked as
it connects, and one of the wrong class raises `TypeError`
([E1136](../reference/diagnostics/e11-1.md#e1136)).

## The default edge

`a ++> b` makes an edge of the built-in type `GenericEdge`, which joins any two
nodes and has no fields. `[a -->]` follows edges of every type;
`[a ->:GenericEdge:->]` only default edges. An edge type you declare is not a
subtype of `GenericEdge`.

## Edge abilities

A walker can visit an edge as well as a node (`visit [edge -->]`). There the
walker's abilities for the edge's type run with `here` the edge, and the edge's
own abilities for the walker's type run with `visitor` the walker
([Visiting edges](visit.md#visiting-edges), [Abilities](abilities.md)).

## What is rejected

An edge type names its endpoints:

```jac
# expect: E2086
node Stop {}

edge Link {}

with entry {
    Stop() +>:Link:+> Stop();
}
```

An endpoint is a node type or a union of node types:

```jac
# expect: E2102
node Stop {}

edge Link: list[Stop] --> Stop {}

with entry {
    print(Stop());
}
```

An endpoint names a type that exists:

```jac
# expect: E2018
node Stop {}

edge Link: Stop --> Station {}

with entry {
    print(Stop());
}
```

An edges-only reference starts at a node, not at an edge:

```jac
# expect: E1177
node Stop {}

edge Link: Stop --> Stop {}

with entry {
    a = Stop();
    a +>:Link:+> Stop();
    e = [edge a ->:Link:->][0];
    print([edge e -->]);
}
```

## Differences from Python and from the reference design

- Python has no edges. A link between two objects there is a field on one of
  them; here it is a third object that both nodes know about.
- In the reference design `a <++> b` and `a <+:E:+> b` make one edge. Here they make two
  edges, one in each direction ([Connecting nodes](connecting.md)).
