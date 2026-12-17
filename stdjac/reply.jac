"""A JSON answer of 200 that carries a value, as the server's own routes give one."""

import json;
import from transport.contract { Response }

def:pub json_ok(data: any) -> Response;
