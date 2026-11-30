graph layers {
    layer game { shooter | shooter_headless; }
}

graph spaces {
    space shooter: native { entry shooter; }

    space headless: native { entry shooter_headless; }

    app shooter { run shooter; }

    app headless { run headless; }
}
