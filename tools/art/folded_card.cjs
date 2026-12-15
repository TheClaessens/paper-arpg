// Offline Wavefront OBJ authoring. Draw in pixels relative to the top left of one
// picture on the sheet. X points right, Y down, Z out towards the viewer.
// The foot is the local pixel that should land on the ground at the origin.
function foldedCard({ sheet: [width, height], crop: [left, top], foot: [cx, base], metresPerPixel }) {
  if (!(width > 0 && height > 0 && metresPerPixel > 0)) throw new Error("Expected positive sheet size and scale");
  const vertices = new Map(), uvs = new Map(), normals = new Map();
  const faces = [];

  // Wavefront indexes start at one. Corners can share a position but have
  // different normals and UVs at the crease between two sheets of card.
  function index(table, values) {
    if (!values.every(Number.isFinite)) throw new Error("Non-finite mesh coordinate");
    const line = values.map(value => +value.toFixed(7)).join(" ");
    if (!table.has(line)) table.set(line, table.size + 1);
    return table.get(line);
  }

  function part(name) {
    faces.push("# " + name);
  }

  function obj(label) {
    const lines = ["# " + label + ". Front is +Z, origin at the foot of the facade. Units are metres."];
    for (const [table, prefix] of [[vertices, "v"], [uvs, "vt"], [normals, "vn"]]) {
      for (const key of table.keys()) lines.push(prefix + " " + key);
    }
    return [...lines, "s off", ...faces, ""].join("\n");
  }

  // A convex planar face. Paint can be a rectangle [left, top, right, bottom]
  // on a quad, or a flat list of (x, y) pairs in the same order as the corners.
  function face(points, paint, outward) {
    if (paint === null) return;
    if (points.length === 4 && paint.length === 4) {
      const [l, t, r, b] = paint;
      paint = [l, t, r, t, r, b, l, b];
    }
    if (points.length < 3 || paint.length !== points.length * 2) throw new Error("Missing face corners");
    const [x, y, z] = points[1].map((v, i) => v - points[0][i]);
    const [a, b, c] = points[2].map((v, i) => v - points[0][i]);
    const normal = [y*c - z*b, z*a - x*c, x*b - y*a];
    const dot = normal.reduce((sum, v, i) => sum + v * outward[i], 0);
    if (!dot) throw new Error("Degenerate face or ambiguous outward direction");
    const length = Math.hypot(...normal);
    // Both Wavefront positions and its texture coordinates increase upwards.
    const ni = index(normals, normal.map((v, i) => (i === 1 ? -v : v) * Math.sign(dot) / length));
    const corners = points.map(([px, py, depth], i) => {
      const pos = index(vertices, [px - cx, base - py, depth].map(v => v * metresPerPixel));
      const uv = [(left + paint[i*2]) / width, 1 - (top + paint[i*2+1]) / height];
      if (uv.some(v => v < 0 || v > 1)) throw new Error("Paint outside the sheet");
      return [pos, index(uvs, uv), ni].join("/");
    });
    // Flipping Y reverses winding. Keep the triangle fronts facing outwards.
    if (dot > 0) corners.reverse();
    for (let i = 1; i + 1 < corners.length; i++) {
      faces.push(["f", corners[0], corners[i], corners[i+1]].join(" "));
    }
  }

  function front(l, t, r, b, z, paint = [l, t, r, b]) {
    face([[l,t,z], [r,t,z], [r,b,z], [l,b,z]], paint, [0,0,1]);
  }

  function side(x, t, b, back, near, sign, paint) {
    face([[x,t,near], [x,t,back], [x,b,back], [x,b,near]], paint, [sign,0,0]);
  }

  function box(l, t, back, r, b, near, facade, wall = facade, cap = wall) {
    front(l, t, r, b, near, facade);
    side(l, t, b, back, near, -1, wall);
    side(r, t, b, back, near, 1, wall);
    face([[l,t,back], [r,t,back], [r,b,back], [l,b,back]], wall, [0,0,-1]);
    face([[l,t,back], [r,t,back], [r,t,near], [l,t,near]], cap, [0,-1,0]);
    face([[l,b,back], [r,b,back], [r,b,near], [l,b,near]], wall, [0,1,0]);
  }

  return { part, face, front, side, box, obj };
}

module.exports = foldedCard;
