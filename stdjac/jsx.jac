obj JsxElement {}

type JsxPage = JsxElement;

type JsxLayout = JsxElement;

obj Ref[T] {
    has current: T | None = None;
}

def new(cls: any, *args: any) -> any;
