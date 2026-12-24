// Petite Enigma I (rotors I à V, réflecteurs B et C, tableau de connexions) pour la page
// de présentation. Même logique que godot/scripts/enigma/enigma_machine.gd, double pas compris.
"use strict";

const ROTORS = {
  I: ["EKMFLGDQVZNTOWYHXUSPAIBRCJ", "Q"],
  II: ["AJDKSIRUXBLHWTMCQGZNPYFVOE", "E"],
  III: ["BDFHJLCPRTXVZNYEIWGAKMUSQO", "V"],
  IV: ["ESOVPZJAYQUIRHXLNFTGKDCMWB", "J"],
  V: ["VZBRGITYUPSDNHLXAWMJQOFECK", "Z"],
};
const REFLECTORS = {
  B: "YRUHQSLDPXNGOKMIEBFZCWVJAT",
  C: "FVPJIAOYEDRZXWGCTKUQSBNMHL",
};
const A = 65;
const idx = (c) => c.charCodeAt(0) - A;
const chr = (i) => String.fromCharCode(A + ((i % 26) + 26) % 26);

/** Trois rotors connus et différents ; renvoie un message d'erreur ou "". */
function rotorsError(names) {
  if (names.length !== 3 || names.some((n) => !Object.hasOwn(ROTORS, n))) return "Il faut trois rotors, de I à V.";
  return new Set(names).size < 3 ? "Chaque rotor ne peut servir qu'une fois." : "";
}

class Enigma {
  constructor({ rotors = ["I", "II", "III"], reflector = "B", rings = "AAA", positions = "AAA", plugs = "" } = {}) {
    const err = rotorsError(rotors);
    if (err) throw new Error(err);
    this.rotors = rotors.map((n) => {
      const [wiring, notch] = ROTORS[n];
      const fwd = [...wiring].map(idx);
      const back = new Array(26);
      fwd.forEach((o, i) => (back[o] = i));
      return { name: n, fwd, back, notch: idx(notch) };
    });
    this.reflector = [...REFLECTORS[reflector]].map(idx);
    this.rings = [...rings].map(idx);
    this.pos = [...positions].map(idx);
    this.plug = [...Array(26).keys()];   // reste sans fiche si la saisie est invalide
    this.setPlugs(plugs);
  }

  /** Paires « AB CD » ; renvoie un message d'erreur ou "". */
  setPlugs(text) {
    const map = [...Array(26).keys()];
    const pairs = text.toUpperCase().split(/\s+/).filter(Boolean);
    if (pairs.length > 13) return "13 paires au plus.";
    for (const p of pairs) {
      if (!/^[A-Z]{2}$/.test(p) || p[0] === p[1]) return `Paire invalide : ${p}`;
      const [a, b] = [idx(p[0]), idx(p[1])];
      if (map[a] !== a || map[b] !== b) return `Lettre déjà branchée : ${p}`;
      map[a] = b;
      map[b] = a;
    }
    this.plug = map;
    return "";
  }

  positions() {
    return this.pos.map(chr).join("");
  }

  /** Avance les rotors (double pas du rotor du milieu compris). */
  step() {
    const [l, m, r] = this.rotors;
    if (this.pos[1] === m.notch) {
      this.pos[0] = (this.pos[0] + 1) % 26;
      this.pos[1] = (this.pos[1] + 1) % 26;
    } else if (this.pos[2] === r.notch) {
      this.pos[1] = (this.pos[1] + 1) % 26;
    }
    this.pos[2] = (this.pos[2] + 1) % 26;
  }

  through(i, c, backward) {
    const shift = this.pos[i] - this.rings[i];
    const table = backward ? this.rotors[i].back : this.rotors[i].fwd;
    return (((table[(((c + shift) % 26) + 26) % 26] - shift) % 26) + 26) % 26;
  }

  /** Une touche : les rotors avancent, puis le courant traverse la machine. */
  press(letter) {
    this.step();
    let c = this.plug[idx(letter)];
    for (let i = 2; i >= 0; i--) c = this.through(i, c, false);
    c = this.reflector[c];
    for (let i = 0; i < 3; i++) c = this.through(i, c, true);
    return chr(this.plug[c]);
  }

  encode(text) {
    return [...text.toUpperCase()].filter((c) => c >= "A" && c <= "Z").map((c) => this.press(c)).join("");
  }
}

if (typeof module !== "undefined") module.exports = { Enigma, rotorsError };

// --- Interface de la page ----------------------------------------------------------
if (typeof document !== "undefined") {
  const ROWS = ["QWERTZUIO", "ASDFGHJK", "PYXCVBNML"];
  const $ = (s) => document.querySelector(s);
  const state = { rotors: ["I", "II", "III"], reflector: "B", rings: "AAA", positions: "AAA", plugs: "" };
  let machine;
  let typed = "";
  let crypted = "";
  let lit = null;

  const groups = (s) => s.replace(/(.{5})/g, "$1 ").trim();

  // Rotors en double : l'erreur reste affichée et la machine précédente est gardée,
  // quel que soit le réglage changé ensuite.
  function build() {
    const double = rotorsError(state.rotors);
    if (double) {
      $("#demo-erreur").textContent = double;
      return;
    }
    machine = new Enigma(state);
    const err = machine.setPlugs(state.plugs);
    $("#demo-erreur").textContent = err;
    showWindows();
  }

  function showWindows() {
    document.querySelectorAll(".fenetre").forEach((w, i) => (w.textContent = machine.positions()[i]));
  }

  function makeBoard(container, cls) {
    for (const row of ROWS) {
      const r = document.createElement("div");
      r.className = "rangee";
      for (const c of row) {
        const k = document.createElement(cls === "touche" ? "button" : "span");
        k.className = cls;
        k.textContent = c;
        k.dataset.lettre = c;
        if (cls === "touche") {
          k.type = "button";
          k.addEventListener("pointerdown", (e) => { e.preventDefault(); down(c); });
          k.addEventListener("pointerup", up);
          k.addEventListener("pointerleave", up);
        }
        r.appendChild(k);
      }
      container.appendChild(r);
    }
  }

  function down(c) {
    if (lit) return;   // une seule touche à la fois, comme sur la machine
    const out = machine.press(c);
    lit = out;
    typed += c;
    crypted += out;
    $(`.lampe[data-lettre="${out}"]`).classList.add("allumee");
    $(`.touche[data-lettre="${c}"]`).classList.add("enfoncee");
    $("#ruban-tape").textContent = groups(typed.slice(-40));
    $("#ruban-chiffre").textContent = groups(crypted.slice(-40));
    showWindows();
  }

  function up() {
    if (!lit) return;
    document.querySelectorAll(".allumee, .enfoncee").forEach((e) => e.classList.remove("allumee", "enfoncee"));
    lit = null;
  }

  makeBoard($("#lampes"), "lampe");
  makeBoard($("#touches"), "touche");

  // Molettes : flèches au-dessus et au-dessous de chaque fenêtre.
  document.querySelectorAll("[data-molette]").forEach((b) =>
    b.addEventListener("click", () => {
      const [i, d] = b.dataset.molette.split(",").map(Number);
      const p = [...machine.positions()];
      p[i] = chr(idx(p[i]) + d);
      state.positions = p.join("");
      machine.pos = [...state.positions].map(idx);
      showWindows();
    })
  );

  for (const [id, key, i] of [["#rotor-g", "rotors", 0], ["#rotor-m", "rotors", 1], ["#rotor-d", "rotors", 2]]) {
    $(id).addEventListener("change", (e) => {
      state.rotors[i] = e.target.value;
      state.positions = machine.positions();
      build();
    });
  }
  $("#reflecteur").addEventListener("change", (e) => { state.reflector = e.target.value; state.positions = machine.positions(); build(); });
  $("#bagues").addEventListener("change", (e) => {
    const v = e.target.value.toUpperCase();
    if (!/^[A-Z]{3}$/.test(v)) { $("#demo-erreur").textContent = "Bagues : trois lettres, par exemple AAA."; return; }
    state.rings = v; state.positions = machine.positions(); build();
  });
  $("#fiches").addEventListener("change", (e) => { state.plugs = e.target.value; state.positions = machine.positions(); build(); });
  $("#effacer").addEventListener("click", () => {
    typed = crypted = "";
    $("#ruban-tape").textContent = $("#ruban-chiffre").textContent = "";
    state.positions = "AAA";
    build();
  });

  // Clavier physique, seulement quand la souris ou le focus est sur la démonstration.
  const demo = $("#demo-machine");
  document.addEventListener("keydown", (e) => {
    if (e.repeat || e.ctrlKey || e.metaKey || e.altKey) return;
    if (!demo.matches(":hover") && !demo.contains(document.activeElement)) return;
    if (e.target.matches("input, select")) return;
    const c = e.key.toUpperCase();
    if (c.length === 1 && c >= "A" && c <= "Z") { e.preventDefault(); down(c); }
  });
  document.addEventListener("keyup", up);

  build();
}
