test "a post is kept with its author and trimmed" {
    made = save_post("amy", "  hello  ");
    assert made is not None and made.text == "hello" and made.author == "amy";
    assert [p.text for p in posts()] == ["hello"];
}

test "an empty or a too long text is refused" {
    assert save_post("amy", "   ") is None;
    assert save_post("amy", "x" * 201) is None;
    assert posts() == [];
}

test "posts saved at once each get a number of their own" {
    crowd = [threading.Thread(target=lambda { save_post("amy", "hi"); }) for i in range(20)];
    for t in crowd {
        t.start();
    }
    for t in crowd {
        t.join();
    }
    assert [p.n for p in posts()] == list(range(1, 21));
}
