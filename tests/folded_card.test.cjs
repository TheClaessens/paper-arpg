// Optional authoring checks. The Godot project runs without Node.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const foldedCard = require("../tools/art/folded_card.cjs");
const { models } = require("../tools/art/quay_models.cjs");

test("a roof rising away from the foot faces up and towards the path", () => {
  const card = foldedCard({ sheet: [200, 400], crop: [20, 40], foot: [10, 20], metresPerPixel: 0.01 });
  card.face([[10, 20, 0], [60, 20, 0], [10, 0, -20]], [10, 20, 60, 20, 10, 0], [0, -1, 0]);
  const lines = card.obj("Roof").split("\n");
  function values(prefix) {
    return lines.filter(line => line.startsWith(prefix + " ")).map(line => line.split(" ").slice(1).map(Number));
  }
  assert.deepEqual(values("v"), [[0, 0, 0], [0.5, 0, 0], [0, 0.2, -0.2]]);
  assert.deepEqual(values("vt"), [[0.15, 0.85], [0.4, 0.85], [0.15, 0.9]]);
  const [[x, y, z]] = values("vn");
  assert.equal(x, 0);
  assert.ok(Math.abs(y - Math.SQRT1_2) < 0.000001);
  assert.equal(y, z);
});

for (const [name, build] of Object.entries(models)) {
  test(name + " reproduces the mesh imported by Godot", () => {
    const file = path.join(__dirname, "../standin_art/coast", name + ".obj");
    const output = build().obj("Folded quay: " + name);
    assert.ok(output === fs.readFileSync(file, "utf8"), "Compare the exported OBJ with " + file);
  });
}

for (const [name, build] of Object.entries(require("../tools/art/post_models.cjs"))) {
  test(name + " reproduces the mesh imported by Godot", () => {
    const file = path.join(__dirname, "../standin_art/post", name + ".obj");
    assert.ok(build().obj(name) === fs.readFileSync(file, "utf8"), "Compare the exported OBJ with " + file);
  });
}
