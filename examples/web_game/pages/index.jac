"""The game's page: the canvas drawn each frame, the keys, sign-in, and the board of best scores."""

import asyncio;
import from js { JsNull }
import from "@jac/runtime" { RemoteRejected, sign_in, sign_out, signed_in_as }

def:pub page -> JsxPage;

def seed_from_url -> int;

def draw(ctx: any, w: World);

def beep(audio: list[any], hz: float);
