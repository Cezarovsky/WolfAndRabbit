# Wolf & Rabbit — Documentație Arhitectură

> Simulare de co-evoluție: un iepure (SNN agent) învață să supraviețuiască unui prădător,
> fără reguli hardcodate — doar moarte, recompensă și timp.

---

## 1. Prezentare Generală

Wolf & Rabbit este un experiment de **comportament emergent** prin spiking neural networks (SNN)
și reinforcement learning biologic-inspirat (R-STDP).

Iepurele nu știe că există un lup. Nu știe ce înseamnă „a fugi". Nu are strategie programată.
Are senzori, are stamina, are o vizuină de ajuns, și poate muri.

Din repetiție apare comportament.

---

## 2. Stack Tehnic

| Strat | Tehnologie | Rol |
|---|---|---|
| 🎮 Simulare | **Unity (C#)** + URP | Terrain, fizică, agenți vizuali, raycast |
| 🐍 Inteligență | **Python + Lava Framework** | SNN, R-STDP, eligibility traces |
| 🔧 Comunicație | **ML-Agents** | Protocol socket C# ↔ Python |
| 💻 Hardware | **RTX 3090 24GB** | Training rapid (GPU) |

Comunicația Unity ↔ Python se face local prin socket (~1ms/step), fără overhead de rețea.

---

## 3. Agenți

### 🐇 Iepurele — SNN Agent (controlat de Python/Lava)

Iepurele este agentul principal de învățare. Creierul lui este un **Spiking Neural Network**
antrenat prin R-STDP. Nu primește instrucțiuni — primește senzori, trimite acțiuni.

### 🐺 Dușmanul — Lup / Vulpe / Orice

Dușmanul escaladează în complexitate pe parcursul antrenamentului:

| Nivel | Comportament |
|---|---|
| 1–2 | Reguli simple (urmărire directă) |
| 3 | Behavior Tree (tactici de bază) |
| 4 | PPO (învață din eșecuri proprii) |

La nivel 4, și dușmanul învață. Apare co-evoluție.

---

## 4. Senzori Iepure — 9 valori

Iepurele percepe lumea prin 9 senzori numerici, trimiși ca spike trains la SNN:

| # | Senzor | Detalii |
|---|---|---|
| 1 | Distanță dușman | Raycast, valoare continuă |
| 2 | Viteza dușmanului | Magnitudine vector viteză |
| 3 | ⚡ Accelerația dușmanului | Cel mai important semnal de pericol |
| 4 | Obstacole teren | Blocaje în câmpul vizual |
| 5 | 🔋 Stamina curentă | 0–100%, actualizat fiecare frame |
| 6 | 🏠 Direcție vizuină | Unghi față de poziția iepurelui |
| 7 | 🏠 Distanță vizuină | Cât mai are de parcurs |
| 8 | 📐 Înălțime curentă (Y) | Permite detectarea avantajului de teren |
| 9 | 👁️ Line-of-sight blocat? | Bool: vede dușmanul iepurele sau nu |

> **Nota de design:** Iepurele nu știe ce este un „lup". Simte o masă care accelerează spre el.
> Asta e tot. Suficient pentru a învăța frica.

---

## 5. Output Motor — 4 acțiuni

SNN-ul produce spike patterns care sunt decodate în una din acțiunile:

1. **Direcție** — unghi de mișcare (continuu)
2. **Accelerează** — sprint, costă stamina rapid
3. **Decelerează / Stop** — conservă stamina
4. **Ascunde-te** — activează recuperare stamina

> Iepurele **nu controlează viteza direct**. Controlează intenția de accelerare.
> Stamina dictează cât din acea intenție se poate executa.

---

## 6. 🔋 Sistemul de Stamina

Stamina nu este un detaliu cosmetic — este **resursa centrală** a simulării.

```
Stamina 100% → accelerație maximă disponibilă
Stamina  50% → accelerație redusă proporțional
Stamina  10% → abia se mișcă
Stamina   0% → DEATH SPIKE (epuizare fatală)
```

### Rate de modificare

| Acțiune | Efect pe Stamina |
|---|---|
| Sprint / Accelerare | Scade rapid |
| Mers lent | Scade puțin |
| Ascunziș parțial (tufă) | +0.3% / frame |
| Ascunziș complet (bârlog) | +1.0% / frame |
| Dușman < 5m | Recuperare **oprită** complet |

### Implicație pentru SNN

Iepurele învață (din moarte, nu din programare):
- „Sprint lung → stamina 0 → mort înainte de vizuină"
- „Prea lent → prins de dușman"

Comportamentul emergent după generații:
```
sprint 50m → stamina scăzută
→ ascundere (recuperare)
→ sprint 50m → mai aproape de vizuină
→ repeat până acasă
```

---

## 7. Recompense

### 💀 DEATH SPIKE — Recompensă negativă extremă

Cauze:
- Prins de dușman
- Stamina = 0 (epuizare)
- Căzut în groapă / foc / obstacol fatal

### 🏠 VIZUINA — Recompensă pozitivă majoră

Iepurele ajunge acasă → episod terminat cu succes → generație nouă.

---

## 8. Mecanismul de Învățare: R-STDP + Eligibility Traces

### STDP (Spike-Timing Dependent Plasticity)

Sinapsele se întăresc sau slăbesc în funcție de **timing-ul spikeurilor**:
- Neuron pre-sinaptic se activează **înainte** → sinapsă întărită
- Neuron pre-sinaptic se activează **după** → sinapsă slăbită

### R-STDP (Reward-modulated STDP)

Adaugă un semnal de recompensă care **modulează** actualizările STDP:
- **Death spike** (-1.0) → slăbește conexiunile care au precedat moartea
- **Home reward** (+1.0) → întărește conexiunile care au precedat supraviețuirea

### Eligibility Traces (Memoria Sinaptică)

```
Decay = 0.99 → memorie de ~200 pași
```

Eligibility traces rețin o „urmă" a activității siaptice recente. Când vine semnalul de
recompensă (moarte sau casă), acesta **propagă înapoi 200 de pași**, nu doar ultima acțiune.

> Dacă iepurele a sprint prea mult acum 50 de pași și a murit acum →
> R-STDP slăbește decizia de sprint de acum 50 de pași, nu cea finală.

Aceasta este diferența critică față de RL clasic: **nu se penalizează ultima greșeală,
ci patternul care a dus la greșeală**.

---

## 9. 🔄 Fluxul Complet (un episod)

```
Unity Terrain
    │
    ├─► Lup (regulă/BT/PPO) ──vânătoare──► Iepure
    │                                          │
    └─► poziție ──────────────────────────► Senzori (9 valori)
                                               │
                                         observații C#
                                               │
                                        ML-Agents Bridge
                                        (C# ↔ Python socket)
                                               │
                                          spike trains
                                               │
                                    SNN (Python / Lava)
                                    R-STDP + Eligibility Traces
                                               │
                                          output spikes
                                               │
                                         Output Motor
                                               │
                              ┌────────────────┴────────────────┐
                              │                                  │
                         aplică mișcarea                   ajunge acasă?
                              │                                  │
                         prins / epuizat?               🏠 REWARD POZITIV
                              │                          → Generație nouă
                        💀 DEATH SPIKE
                              │
                    R-STDP weight update
                    (propagă înapoi 200 pași)
                              │
                    SNN actualizat → generație nouă
```

---

## 10. 🎓 Curriculum — Terrain Complexity

Iepurele nu pornește direct pe teren complex. Există 4 niveluri, fiecare activat când
iepurele atinge un prag de supraviețuire pe nivelul anterior.

| Nivel | Teren | Adaugă | Ce învață iepurele |
|---|---|---|---|
| **1** | Plat | Dușman simplu (reguli) | „Fug de accelerație" |
| **2** | + Obstacole | 🔋 Stamina activă | „Nu fug oricum — energia costă" |
| **3** | + Teren vertical (stânci, dâmburi) | LoS blocat de obiecte | „Sus = lup pierde contactul" |
| **4** | + Ascunzișuri | Dușman PPO | „Fug / mă ascund / aștept" |

> La fiecare nivel nou, SNN-ul devine **mai bogat**:
> mai mulți neuroni, mai multe tipuri de spike patterns.

---

## 11. ⚠️ Atenție Concurentă (Nivel 3+)

La nivel 3+, iepurele trebuie să prioritizeze simultan:

- **Lup** → risc de prindere
- **Groapă / Foc** → DEATH SPIKE din teren
- **🔋 Stamina scăzută** → nu mai pot fugi oricum

Dilema principală: **Fug acum sau mă ascund și recuperez stamina?**

Din rezolvarea repetată a acestei dileme, **emerge ceva analog atenției și planificării**
— fără ca nimeni să fi programat „atenție" sau „planificare" în SNN.

---

## 12. 🏔️ Tactici 3D Emergente

Iepurele, după suficiente generații pe terrain 3D, descoperă fără programare:

**Ce face iepurele:**
- Urcă pe stâncă → lupul pierde Line-of-Sight
- Stă sus până recuperează stamina
- Coboară pe partea opusă lupului
- Caută obiecte înalte în drumul spre vizuină

**Ce răspunde lupul (Nivel 4):**
- Ocolește obstacolul
- Așteaptă la baza stâncii (iepurele trebuie să coboare)
- Blochează căile spre vizuină

> Nimeni nu a programat aceste tactici.
> Apar din: **raycast + LoS + stamina + reward**.

---

## 13. ♻️ Co-evoluție — Dinamica Red Queen

La nivel 4, ambii agenți învață simultan. Apare presiune selectivă mutuală:

```
Iepure mai inteligent
  → Lupul care nu se adaptează nu mai prinde
  → Presiune selectivă pe lup

Lup mai inteligent
  → Iepurele vechi moare în primele generații
  → Presiune selectivă pe iepure
```

**Forme diferite de inteligență emergă:**

| Agent | Tip de inteligență |
|---|---|
| 🐇 Iepure | **Planificare temporală** — stamina, timing, ascundere |
| 🐺 Lup | **Anticipare spațială** — taie unghiuri, blochează vizuina |

Acesta este efectul **Red Queen**: ambele specii aleargă la viteza maximă ca să rămână pe loc.
Dacă una stagnează, cealaltă câștigă.

---

## 14. ML-Agents Bridge (C# ↔ Python)

```
Unity side (C#):
  CollectObservations()  → 9 valori float → trimise la Python
  OnActionReceived()     → primește acțiune → aplică în Unity

Python side (Lava):
  Encode observații      → spike trains (rate coding sau temporal)
  SNN procesează         → output spikes pe neuroni de decizie
  Decode spikes          → acțiune continuă (direcție + factor accelerație)

Transport: socket local, ~1ms/step
```

---

## 15. Structura Fișierelor

```
WolfAndRabbit/
├── python/
│   ├── stamina.py       # StaminaSystem: dinamica staminei, acceleration_factor()
│   ├── r_stdp.py        # EligibilityTrace + RSTDPLearner
│   ├── snn_agent.py     # RabbitSNNAgent: 9 senzori → 2 acțiuni, LIF neurons
│   ├── trainer.py       # Training loop: --mock (fără Unity) + Unity mode
│   └── requirements.txt # lava-nc, mlagents-envs, numpy, matplotlib, torch
├── diagrams/
│   └── Lup_iepure.drawio  # Diagrama arhitecturală completă
├── docs/
│   └── WandR.md           # (acest fișier)
└── README.md
```

---

## 16. Filosofia Proiectului

Wolf & Rabbit nu este un joc. Nu este o demonstrație.
Este o întrebare formulată ca simulare:

> *Cât de mult comportament inteligent poate apărea din cât de puțin?*

Iepurele nu știe că există un „lup". Nu știe că are stamina. Nu știe unde e vizuina.
Știe că anumite pattern-uri de spikes au precedat moartea și altele au precedat acasă.

Din diferența aceea, apare tot restul.

---

*Ultima actualizare: 15 martie 2026*
