graph layers {
    vite | "vite.serve" | "vite-plugin" | "jac-vite";
}

graph import {
    "vite-plugin" --> vite { prepare }
    "vite-plugin" --> "vite.serve" { prepare }
}
