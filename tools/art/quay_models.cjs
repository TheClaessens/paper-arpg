// Rebuild the four meshes into a new directory for inspection.
// Run node tools/art/quay_models.cjs <new-directory> from the project root.
// Paint coordinates are relative to the named print on its original sheet.
const fs = require("node:fs");
const path = require("node:path");
const foldedCard = require("./folded_card.cjs");

const F = [0, 0, 1],
  B = [0, 0, -1],
  R = [1, 0, 0],
  L = [-1, 0, 0],
  U = [0, -1, 0],
  D = [0, 1, 0];

// The quay adds pitched roofs, steps, chimneys and supports to the basic faces.
function building(options) {
  const card = foldedCard(options);
  const { part, face, box } = card;
  const {
    foot: [, floor],
    metresPerPixel: scale,
  } = options;
  function stepped(steps, z, d) {
    for (const [l, t, r, b] of steps) {
      box(l, t, z - d, r, b, z, [l, t, r, b], [r - 15, t + 2, r - 4, b - 1], [l + 5, t + 3, r - 4, t + 11]);
    }
  }
  function gable(x0, x1, peak, top, bot, z, tex) {
    face(
      [
        [x0, bot, z],
        [peak, top, z],
        [x1, bot, z],
      ],
      tex,
      F,
    );
  }
  // The ridge runs along Z. On both slopes, lift each lower edge and fill
  // the exposed thickness, end caps and underside with a cut-edge swatch.
  function roof(cx, y, half, rise, back, front, rows, tex, edge, lip = 7) {
    part("Folded roof and overlapping courses");
    for (const sign of [-1, 1]) {
      const at = (d, b, h = 0) => [cx + sign * half * d, y + rise * d - h, b];
      for (let j = 0; j < rows; j++) {
        const a = j / rows,
          b = (j + 1) / rows;
        const lift = lip * 0.79;
        const p = at(a, front),
          q = at(a, back),
          r = at(b, back, lift),
          s = at(b, front, lift);
        // Each strip carries several tiles. Stagger the seams in alternate rows.
        const splits = j % 2 ? [0, 0.28, 0.66, 1] : [0, 0.37, 0.75, 1];
        for (let i = 0; i < 3; i++) {
          const z = front + (back - front) * splits[i],
            w = front + (back - front) * splits[i + 1];
          const paint = tex[(i + j * 2 + (sign < 0 ? 1 : 0)) % tex.length];
          face([at(a, z), at(a, w), at(b, w, lift), at(b, z, lift)], paint, [sign, -1, 0]);
        }
        face([s, r, at(b, back, -lip * 0.48), at(b, front, -lip * 0.48)], edge, [sign, 0, 0]);
        face([s, at(b, front, -lip), at(a, front, -lip), p], edge, F);
        face([r, at(b, back, -lip), at(a, back, -lip), q], edge, B);
        face([at(b, front, -lip), at(b, back, -lip), at(a, back, -lip), at(a, front, -lip)], edge, D);
      }
    }
    box(cx - lip, y - lip, back - 2, cx + lip, y + lip, front + 2, edge, tex[0], tex[0]);
  }
  function pier(left, right, back, plank, post, cap) {
    part("Sill and piles down to the sea");
    // Convert distances below the pier from metres to local pixels.
    const h = 1 / scale,
      z = -0.64 * h,
      w = 0.115 * h;
    box(left - 8, floor, back - 13, right + 8, floor + 0.09 * h, z, post, plank, cap);
    for (const x of [left, right - w]) {
      box(x, floor + 0.08 * h, back, x + w, floor + 1.12 * h, back + w, post, post, cap);
      box(x - 3, floor + 0.11 * h, back - 3, x + w + 3, floor + 0.16 * h, back + w + 3, plank, plank, cap);
    }
  }
  function porch(cx, t, w, dep, wall, cap) {
    box(cx - w * 0.5, t - 14, -6, cx + w * 0.5, t, dep, wall, wall, cap);
    box(cx - w * 0.44, t - 31, -3, cx + w * 0.44, t - 14, dep * 0.55, wall, wall, cap);
  }
  function stack(x, y, z, w, h, body, stone, top, inside) {
    part("Chimney");
    box(x, y + 21, z, x + w, y + h, z + w, body, body, stone);
    box(x - 6, y + 11, z - 6, x + w + 6, y + 27, z + w + 6, stone, stone, stone);
    box(x + 3, y, z + 3, x + w - 3, y + 11, z + w - 3, top, top, top);
    box(x + 8, y - 1, z + 8, x + w - 8, y, z + w - 8, inside, inside, inside);
  }

  return { ...card, stepped, gable, roof, pier, porch, stack };
}

// wharf.png
function blueCottage() {
  const card = building({ sheet: [1536, 1024], crop: [556, 24], foot: [186, 500], metresPerPixel: 0.00465 });
  const { part, face, front, side, box, stepped, gable, roof, pier, porch, stack } = card;

  const stone = [250, 105, 268, 116],
    sill = [118, 477, 223, 493],
    base = [43, 459, 132, 498];
  const clay = [326, 169, 370, 166, 390, 193, 348, 197],
    edge = [310, 156, 358, 164];
  part("Stepped front and timber sides");
  stepped(
    [
      [153, 10, 217, 55],
      [123, 55, 243, 101],
      [92, 101, 272, 147],
      [58, 147, 305, 190],
      [27, 190, 335, 209],
      [37, 209, 335, 241],
    ],
    0,
    13,
  );
  front(7, 241, 333, 501, 0);
  box(46, 235, -226, 331, 456, -2, null, [341, 249, 389, 238, 389, 432, 341, 453], stone);
  box(39, 454, -229, 334, 500, 0.5, [40, 456, 129, 497], base, base);
  front(115, 450, 250, 488, 2);
  for (const x of [44, 320]) {
    box(x, 236, -229, x + 13, 454, -216, stone, [317, 253, 331, 449], stone);
    box(x, 236, -14, x + 13, 454, -1, stone, [317, 253, 331, 449], stone);
  }
  part("Window reveals and raised planters");
  for (const sign of [-1, 1]) {
    const x = sign < 0 ? 45 : 332;
    side(x + 3 * sign, 296, 373, -162, -57, sign, [74, 207, 179, 280]);
    side(x + 5 * sign, 370, 391, -145, -72, sign, [85, 281, 165, 307]);
    box(x - 6, 370, -144, x + 6, 397, -78, [139, 305, 151, 323], [94, 306, 153, 323], [95, 283, 150, 304]);
  }
  for (const x of [98, 224]) {
    box(x, 207, 0, x + 57, 217, 8, [x, 207, x + 57, 217], stone, [x, 207, x + 57, 216]);
    box(
      x - 2,
      301,
      -1,
      x + 56,
      323,
      17,
      [x, 301, x + 56, 323],
      [x + 42, 309, x + 55, 322],
      [x, 288, x + 56, 302],
    );
    front(x - 19, 271, x + 71, 311, 19);
  }
  porch(184, 500, 114, 57, [117, 495, 225, 510], sill);
  box(131, 335, 0, 243, 352, 29, [132, 335, 243, 352], stone, sill);
  gable(131, 243, 187, 314, 335, 29, [131, 335, 186, 314, 243, 335]);
  for (const s of [-1, 1]) {
    face(
      [
        [187, 314, 0],
        [187, 314, 30],
        [187 + 56 * s, 335, 30],
        [187 + 56 * s, 335, 0],
      ],
      sill,
      [s, -1, 0],
    );
  }
  const redTiles = [
    [305, 133, 353, 133, 373, 159, 326, 163],
    [329, 169, 369, 165, 389, 194, 346, 198],
    [348, 207, 397, 200, 415, 225, 357, 237],
  ];
  roof(186, 36, 167, 213, -244, -5, 7, redTiles, edge);
  pier(39, 334, -229, [45, 410, 61, 453], [341, 256, 351, 306], base);
  stack(82, 12, -175, 39, 202, [295, 52, 328, 128], [290, 54, 326, 71], clay, [161, 398, 177, 432]);
  return card;
}

// village.png
function limewashCottage() {
  const card = building({ sheet: [2172, 724], crop: [10, 8], foot: [326, 661], metresPerPixel: 0.00347 });
  const { part, front, side, box, stepped, gable, roof, pier, stack } = card;

  const wall = [107, 279, 171, 332],
    block = [395, 525, 423, 584],
    brick = [170, 97, 195, 152];
  const tile = [
      [384, 148, 452, 155, 479, 185, 407, 182],
      [435, 199, 481, 199, 509, 223, 457, 221],
      [510, 266, 552, 265, 572, 294, 534, 299],
      [567, 349, 632, 346, 651, 373, 601, 377],
      [606, 391, 678, 385, 700, 416, 631, 423],
    ],
    lip = [222, 141, 251, 154];
  part("Limewash and stepped gable");
  box(61, 306, -318, 416, 662, -2, wall, [114, 281, 157, 329], wall);
  box(57, 619, -320, 419, 665, -1, brick, [176, 96, 197, 145], block);
  front(15, 324, 385, 673, 0);
  front(58, 282, 416, 324, 0);
  front(361, 296, 381, 420, 1, [108, 302, 145, 347]);
  stepped(
    [
      [249, 90, 313, 135],
      [207, 135, 344, 178],
      [167, 178, 376, 223],
      [126, 223, 394, 266],
      [87, 266, 415, 282],
    ],
    0,
    17,
  );
  front(76, 282, 88, 324, 2);
  front(215, 266, 325, 400, 3);
  for (const x of [55, 391]) {
    box(x, 311, -326, x + 28, 660, -299, brick, brick, wall);
    box(x, 330, -25, x + 20, 658, -3, brick, brick, wall);
  }
  side(58, 387, 527, -249, -66, -1, [159, 257, 358, 405]);
  box(43, 514, -214, 64, 537, -97, block, [209, 378, 314, 399], wall);
  box(211, 635, -8, 349, 668, 69, [170, 112, 192, 132], brick, [264, 61, 304, 78]);
  box(219, 609, -2, 341, 635, 35, [185, 91, 209, 111], brick, [264, 61, 304, 78]);
  roof(241, 89, 213, 237, -341, -13, 6, tile, lip, 10);
  stack(117, 16, -202, 62, 286, brick, [201, 55, 248, 81], [175, 34, 214, 58], [273, 186, 288, 204]);
  part("Projecting wing");
  box(378, 415, -260, 598, 661, 48, wall, [118, 277, 157, 322], block);
  box(382, 416, -258, 403, 661, 51, [382, 429, 400, 651], brick, wall);
  front(377, 423, 599, 662, 49);
  gable(375, 601, 499, 291, 425, 49, [375, 425, 499, 291, 601, 425]);
  side(600, 474, 588, -162, -34, 1, [418, 428, 587, 563]);
  roof(489, 286, 136, 157, -294, 62, 4, tile, lip, 9);
  stack(
    515,
    149,
    -220,
    56,
    231,
    [597, 226, 631, 296],
    [590, 196, 640, 222],
    [586, 152, 626, 192],
    [273, 186, 288, 204],
  );
  front(521, 468, 663, 676, 58);
  pier(61, 416, -318, brick, [169, 277, 187, 360], wall);
  pier(416, 598, -260, brick, [169, 277, 187, 360], wall);

  return card;
}

// village.png
function netShed() {
  const card = building({ sheet: [2172, 724], crop: [1502, 24], foot: [221, 651], metresPerPixel: 0.00321 });
  const { part, face, front, side, box, gable, roof, pier } = card;

  part("Net shed with a ring and float lines");
  const timber = [389, 431, 421, 574],
    oak = [141, 371, 367, 382];
  box(53, 338, -302, 414, 649, -2, null, [430, 372, 624, 356, 622, 623, 431, 646], timber);
  front(3, 354, 422, 658, 0);
  gable(27, 410, 210, 111, 355, 0, [27, 355, 210, 111, 410, 355]);
  front(12, 327, 68, 366, 1);
  front(368, 333, 424, 376, 1);
  for (const x of [45, 397]) {
    box(x, 356, -310, x + 25, 646, -285, oak, timber, oak);
    box(x, 362, -23, x + 25, 644, -1, oak, timber, oak);
  }
  box(137, 365, 0, 373, 389, 10, oak, timber, oak);
  front(143, 389, 375, 649, 4);
  const shingle = [284, 154, 372, 147, 398, 192, 321, 199];
  roof(
    227,
    110,
    220,
    257,
    -330,
    8,
    5,
    [shingle, [394, 303, 479, 299, 523, 342, 434, 347], [528, 301, 617, 289, 652, 329, 569, 340]],
    [248, 131, 288, 148],
    12,
  );
  part("Raised lifebuoy");
  for (let i = 0; i < 24; i++) {
    const ring = (r, k, z) => [221 + r * Math.cos((k * Math.PI) / 12), 284 + r * Math.sin((k * Math.PI) / 12), z];
    const outer = ring(64, i, 16),
      next = ring(64, i + 1, 16),
      inner = ring(32, i, 16),
      n = ring(32, i + 1, 16);
    face(
      [outer, next, n, inner],
      [...outer.slice(0, 2), ...next.slice(0, 2), ...n.slice(0, 2), ...inner.slice(0, 2)],
      F,
    );
    const axis = [outer[0] - 221, outer[1] - 284, 0];
    const ink = Math.floor((i + 3) / 6) % 2 ? [218, 228, 228, 240] : [253, 252, 268, 266];
    face([outer, ring(64, i, 0), ring(64, i + 1, 0), next], ink, axis);
    face(
      [inner, ring(32, i, 0), ring(32, i + 1, 0), n],
      ink,
      axis.map((v) => -v),
    );
  }
  pier(53, 414, -302, [158, 418, 182, 460], [250, 423, 275, 463], timber);
  part("Gull and dormer");
  front(242, 13, 367, 116, -151);
  for (const sign of [-1, 1]) {
    const x = 221 + sign * 147,
      a = 221 + sign * 42,
      back = -233,
      fore = -113;
    const f = sign > 0 ? R : L;
    side(x, 172, 267, back, fore, sign, [423, 193, 536, 273]);
    face(
      [
        [x, 173, fore],
        [x, 173, back],
        [x, 113, -173],
      ],
      [424, 193, 542, 193, 495, 116],
      f,
    );
    for (const e of [-1, 1]) {
      const z = -173 + e * 72;
      face(
        [
          [x, 115, -173],
          [a, 115, -173],
          [a, 192, z],
          [x, 192, z],
        ],
        shingle,
        [0, -1, e],
      );
      face(
        [
          [x, 115, -173],
          [x, 192, z],
          [x, 204, z],
          [x, 129, -173],
        ],
        oak,
        f,
      );
    }
    face(
      [
        [a, 185, fore],
        [x, 185, fore],
        [x, 270, fore],
        [a, 270, fore],
      ],
      timber,
      F,
    );
  }

  return card;
}

// tackle.png
function fishCrate() {
  const card = foldedCard({ sheet: [1536, 1024], crop: [562, 143], foot: [159, 310], metresPerPixel: 0.00182 });
  const { part, face, box } = card;

  part("Slatted crate and catch");
  box(
    15,
    141,
    -213,
    302,
    311,
    0,
    [16, 119, 302, 199, 301, 311, 16, 235],
    [310, 201, 420, 119, 420, 234, 308, 306],
    [30, 113, 176, 35, 422, 96, 301, 185],
  );
  for (const y of [122, 255]) {
    box(
      9,
      y,
      -217,
      308,
      y + 53,
      7,
      [184, 162, 292, 190, 292, 224, 184, 199],
      y === 122 ? [310, 189, 424, 105, 423, 153, 310, 233] : [313, 274, 418, 196, 418, 229, 313, 303],
      [179, 173, 284, 198, 284, 207, 182, 186],
    );
  }
  face(
    [
      [22, 80, -191],
      [294, 80, -191],
      [294, 129, -13],
      [22, 129, -13],
    ],
    [40, 79, 224, 4, 383, 77, 162, 170],
    U,
  );
  for (let k = 0; k < 2; k++) {
    const fish = [
      [40, 42],
      [99, 60],
      [169, 23],
      [273, 14],
      [320, 23],
      [342, 27],
      [311, 72],
      [236, 99],
      [130, 96],
      [107, 84],
      [66, 108],
      [79, 79],
    ];
    const p = ([x, y]) => [0.87 * x + k * 19, 16 + y * 0.57 + k * 14, -220 + y * 0.73 + k * 77];
    const c = [175, 69];
    for (let j = 0; j < fish.length; j++) {
      const a = fish[j],
        b = fish[(j + 1) % fish.length];
      face([p(c), p(a), p(b)], [...c, ...a, ...b], [0, -1, 1]);
    }
  }
  face(
    [
      [51, 142, 8],
      [182, 132, 8],
      [148, 283, 49],
      [19, 275, 49],
    ],
    [38, 153, 179, 137, 172, 297, 38, 289],
    F,
  );

  return card;
}

const models = {
  blue_cottage: blueCottage,
  limewash_cottage: limewashCottage,
  net_shed: netShed,
  fish_crate: fishCrate,
};
if (require.main === module) {
  const directory = process.argv[2];
  if (!directory) throw new Error("Provide a new output directory");
  fs.mkdirSync(directory);
  for (const [name, build] of Object.entries(models)) {
    const mesh = build().obj("Folded quay: " + name);
    fs.writeFileSync(path.join(directory, name + ".obj"), mesh, { flag: "wx" });
  }
}
module.exports = { building, models };
