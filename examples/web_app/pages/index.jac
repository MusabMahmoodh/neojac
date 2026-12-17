"""The board's page: sign-in, a form that posts, and the posts, which the server's stream keeps current."""

import from "@jac/runtime" { RemoteError, sign_in, sign_out, signed_in_as }

def:pub page -> JsxPage;
