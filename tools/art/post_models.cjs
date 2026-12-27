// Rebuild the sorting room and tower pieces with node tools/art/post_models.cjs <new-directory>.
// Coordinates are on post_wall.png, post_plants.png and lantern_plants.png.
const fs = require("node:fs");
const path = require("node:path");
const foldedCard = require("./folded_card.cjs");

function sortingCase() {
  const card = foldedCard({ sheet: [2172, 724], crop: [0, 0], foot: [398, 646], metresPerPixel: 0.004 });
  const { box, part, face } = card;
  const wood = [148, 603, 637, 635], edge = [182, 586, 598, 594];
  const back = -218;
  part("Plinth, three stepped banks of pigeonholes and their shelves");
  box(41, 582, back - 12, 750, 646, 31, [41, 582, 750, 646], wood, edge);
  for (const [left, top, right, bottom, dividers] of [
    [57, 372, 735, 582, [202, 335, 458, 592]],
    [136, 262, 659, 372, [272, 395, 521]],
    [228, 185, 568, 262, []],
  ]) {
    box(left, top, back, right, bottom, -33, [left, top, right, bottom], wood, edge);
    for (const x of [left + 6, ...dividers, right - 6]) {
      box(x - 6, top, -35, x + 6, bottom, 1, [x - 6, top, x + 6, bottom], wood, edge);
    }
    box(left - 4, top - 8, back - 3, right + 4, top + 5, 10, [left, top - 8, right, top + 5], wood, edge);
  }
  box(63, 478, -36, 728, 491, 9, [63, 478, 728, 491], wood, edge);
  part("Gable and projecting red seal");
  const peak = [399, 48, 0];
  for (const x of [233, 565]) {
    const corner = [x, 201, 0];
    const paint = [399, 48, x, 201, 399, 201];
    face([peak, corner, [399, 201, 0]], paint, [0, 0, 1]);
    const roof = [[399, 44, 13], [x, 194, 13], [x, 194, back - 15], [399, 44, back - 15]];
    face(roof, wood, [0, -1, 0]);
    face([roof[0], roof[1], [x, 210, 13], [399, 60, 13]], edge, [0, 0, 1]);
    face([[399, 48, back], [x, 201, back], [399, 201, back]], [148, 603, 635, 634, 150, 635], [0, 0, -1]);
  }
  box(332, 182, -6, 467, 261, 19, [332, 182, 467, 261], wood, edge);
  return card;
}

function parcels() {
  const card = foldedCard({ sheet: [1536, 1024], crop: [0, 0], foot: [747, 480], metresPerPixel: 0.00265 });
  const { box, front, part } = card;
  const brown = [541, 367, 607, 432], kraft = [843, 277, 885, 331], tape = [626, 370, 634, 434];
  function parcel(x, bottom, depth, width, height, paint) {
    const top = bottom - height;
    const back = depth - width * 0.8;
    const knot = x + width * 0.47;
    box(x, top, back, x + width, bottom, depth, paint, brown, kraft);
    box(x - 3, top - 6, back - 3, x + width + 3, top + 12, depth + 3, kraft, brown);
    box(knot - 6, top - 9, back - 4, knot + 6, top + 13, depth + 5, tape);
    front(knot - 50, top - 46, knot + 50, top + 20, depth + 7, [650, 79, 764, 150]);
  }
  part("Wrapped parcels with overlapping lids and paper bows");
  parcel(535, 480, -12, 230, 156, [535, 345, 766, 473]);
  parcel(762, 480, 12, 171, 106, [795, 414, 996, 478]);
  parcel(594, 318, -58, 154, 111, [640, 170, 800, 249]);
  return card;
}

// The tall signal has an open trestle. The small garden lamp uses the same house on a short foot.
function beacon(tall) {
  const card = foldedCard({ sheet: [1536, 1024], crop: [0, 0], foot: [0, 0], metresPerPixel: tall ? 0.009 : 0.0045 });
  const { box, part, face } = card;
  const blue = [1236, 304, 1252, 342], slate = [1214, 137, 1285, 151];
  const rim = [1183, 259, 1267, 269], gold = [1200, 212, 1207, 240];
  const sill = tall ? -188 : -48;
  part("Base, posts and cross braces");
  box(-67, -17, -135, 67, 0, -1, slate, blue, rim);
  if (tall) {
    for (const x of [-55, 55]) {
      for (const z of [-123, -13]) box(x - 9, sill, z - 9, x + 9, -15, z + 9, blue, slate);
    }
    for (const x of [-62, 62]) {
      face([[-x, -25, -2], [-x, -48, -2], [x, -171, -2], [x, -148, -2]], slate, [0, 0, 1]);
      face([[x, -25, -12], [x, -48, -12], [x, -171, -124], [x, -148, -124]], slate, [x, 0, 0]);
    }
    box(-66, -53, -134, 66, -40, 0, rim, blue);
    box(-66, -155, -134, 66, -142, 0, rim, blue);
  } else {
    box(-29, sill, -97, 29, -15, -39, blue, slate);
  }
  part("Brass sill, four glazed walls and corner posts");
  box(-81, sill - 13, -149, 81, sill + 6, 13, rim, blue, slate);
  box(-75, sill - 19, -143, 75, sill - 13, 7, gold);
  const eaves = sill - 126;
  const window = [1181, 169, 1267, 255];
  box(-62, eaves, -130, 62, sill - 19, -6, window, window, slate);
  for (const x of [-62, 62]) {
    for (const z of [-130, -6]) box(x - 7, eaves, z - 7, x + 7, sill - 18, z + 7, blue, slate);
  }
  part("Overhanging hipped roof and finial");
  box(-97, eaves - 8, -165, 97, eaves + 5, 29, rim, blue, slate);
  const peak = [0, eaves - 72, -68];
  const corners = [[-97, 29], [97, 29], [97, -165], [-97, -165]];
  for (let i = 0; i < 4; i++) {
    const [x, z] = corners[i], [a, b] = corners[(i + 1) % 4];
    face([[x, eaves - 8, z], [a, eaves - 8, b], peak], [1149, 151, 1363, 151, 1263, 98], [0, -1, 0]);
  }
  box(-9, eaves - 87, -77, 9, eaves - 66, -59, slate, blue, gold);
  return card;
}

const models = { sorting_case: sortingCase, parcels, signal: () => beacon(true), lamp: () => beacon(false) };
if (require.main === module) {
  const folder = process.argv[2];
  fs.mkdirSync(folder);
  for (const [name, build] of Object.entries(models)) {
    fs.writeFileSync(path.join(folder, name + ".obj"), build().obj(name), { flag: "wx" });
  }
}
module.exports = models;
