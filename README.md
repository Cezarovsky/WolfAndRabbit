# Wolf & Rabbit — SNN Neuromorphic Predator-Prey Simulation

Simulare predator-prey cu Spiking Neural Network (iepure) vs AI Agent (lup).

## Arhitectură

```
Unity (C#)  ←→  ML-Agents socket  ←→  Python (Lava SNN)
```

- **Unity**: simulare, fizică, teren 3D URP, line-of-sight
- **Python**: SNN + R-STDP + eligibility traces
- **ML-Agents**: protocol de comunicare

## Structură

```
WolfAndRabbit/
├── python/              ← SNN agent + training
│   ├── stamina.py       ← dynamics stamina
│   ├── r_stdp.py        ← R-STDP + eligibility traces
│   ├── snn_agent.py     ← agent complet
│   ├── trainer.py       ← training loop Unity/mock
│   └── requirements.txt
├── diagrams/            ← Lup_iepure.drawio
├── docs/                ← documentație
└── README.md
```

## Senzori iepure (9)

| # | Senzor | Observație |
|---|--------|------------|
| 0 | Distanță dușman | Raycast |
| 1 | Viteza dușmanului | — |
| 2 | Accelerația dușmanului | ⚡ semnal primar de pericol |
| 3 | Obstacole teren | Bool |
| 4 | Stamina curentă | 0-100% |
| 5 | Direcție vizuină | Unghi normalizat |
| 6 | Distanță vizuină | — |
| 7 | Înălțime Y | Pentru tactici 3D |
| 8 | Line-of-sight blocat | Bool |

## Comportamente emergente (fără programare explicită)

- **Sprint-ascundere-sprint** → din presiunea stamina + vizuină
- **Urcă pe stânci** → din line-of-sight + supraviețuire mai lungă
- **Anticipare oboseală** → din R-STDP pe trace-uri ~200 pași
- **Red Queen co-evoluție** → lup PPO răspunde la iepure SNN

## Instalare

```bash
cd python
pip install -r requirements.txt
```

## Rulare

```bash
# Fără Unity (mock, pentru test rapid)
python trainer.py --mock --episodes 200

# Cu Unity (editorul deschis cu scena RabbitSNN)
python trainer.py
```
