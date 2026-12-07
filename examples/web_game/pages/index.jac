import from js { js_set_item, js_promise, JsNull }
import from "@jac/runtime" { RemoteRejected, sign_in, sign_out, signed_in_as }

def:pub page -> JsxPage;

def seed_from_url -> int;

def draw(ctx: any, w: World);

def beep(audio: list[any], hz: float);
