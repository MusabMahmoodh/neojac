"""The server: a board of posts, its live stream for the page, and the same board as plain HTTP routes."""

import json;
import threading;
import from stdjac { Request, Response, caller }

node Post {
    has n: int,
        author: str,
        text: str;
}

obj PostView {
    has n: int,
        author: str,
        text: str;
}

glob changed: threading.Condition = threading.Condition(),
     version: int = 0;

def posts -> list[PostView];

def save_post(author: str, text: str) -> PostView | None;

def:prot add_post(text: str) -> PostView | None;

def:pub watch_posts -> Iterator[list[PostView]];

def reply(status: int, data: dict[str, any]) -> Response;

def as_json(p: PostView) -> dict[str, any];

@restspec(method=HTTPMethod.GET, path="/healthz", envelope=False)
def:pub healthz -> str;

@restspec(method=HTTPMethod.GET, path="/api/posts")
def:pub list_route(asked: Request) -> Response;

@restspec(method=HTTPMethod.GET, path="/api/posts/{n}")
def:pub one_route(asked: Request, n: str) -> Response;

@restspec(method=HTTPMethod.POST, path="/api/posts")
def:prot add_route(asked: Request) -> Response;
