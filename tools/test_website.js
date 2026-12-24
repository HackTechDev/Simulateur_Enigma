// Tests de la démonstration du site (website/enigma.js), avec une page factice.
// Lancer : node tools/test_website.js   (code de sortie 0 si tout passe)
"use strict";
const test = require("node:test");
const assert = require("node:assert");
const path = require.resolve("../website/enigma.js");
const { Enigma, rotorsError } = require(path);

test("référence AAAAA", () => assert.equal(new Enigma().encode("AAAAA"), "BDZGO"));

test("Barbarossa 1941", () => {
  const m = new Enigma({ rotors: ["II", "IV", "V"], rings: "BUL", positions: "BLA", plugs: "AV BS CG DL FU HZ IN KM OW RX" });
  assert.equal(m.encode("EDPUDNRGYSZRCXNUYTPOMRMBOFKTBZ"), "AUFKLXABTEILUNGXVONXKURTINOWAX");
});

test("rotors en double ou inconnus refusés", () => {
  assert.equal(rotorsError(["I", "II", "III"]), "");
  assert.throws(() => new Enigma({ rotors: ["I", "I", "III"] }), /qu'une fois/);
  assert.throws(() => new Enigma({ rotors: ["I", "II", "IX"] }), /de I à V/);
});

test("page : un doublon reste signalé et n'est jamais appliqué", () => {
  const element = () => ({
    textContent: "", dataset: {}, on: {}, classList: { add() {}, remove() {} },
    addEventListener(type, f) { this.on[type] = f; }, appendChild() {},
  });
  const found = {};
  const get = (s) => (found[s] ??= element());
  const windows = [element(), element(), element()];
  global.document = {
    querySelector: get, createElement: element, addEventListener() {},
    querySelectorAll: (s) => (s === ".fenetre" ? windows : []),
  };
  delete require.cache[path];
  require(path);
  const change = (id, value) => get(id).on.change({ target: { value } });
  const shown = () => windows.map((w) => w.textContent).join("");
  const error = () => get("#demo-erreur").textContent;
  assert.equal(shown(), "AAA");
  change("#rotor-g", "II");
  assert.match(error(), /qu'une fois/);
  change("#bagues", "BBB");
  assert.match(error(), /qu'une fois/);
  change("#rotor-m", "I");
  assert.equal(error(), "");
  assert.equal(shown(), "AAA");
  delete global.document;
});
