# Initial architecture

## Runtime shape

The game will use a dedicated-server, server-authoritative client-server model. Clients collect input and request actions. The server validates and simulates movement, combat, health, abilities, objectives and match state. Clients predict their own movement, reconcile to server snapshots and interpolate remote players.

Gameplay configuration will live in typed Godot `Resource` files. Runtime state will remain separate from shared configuration. Player functionality will be composed from focused components for input, movement, camera, health, weapons, class abilities, networking and presentation.

## Phase 0 project layout

Only files needed to prove startup are present initially. Gameplay directories will be added when their first implementation needs them.

```text
project/
├── project.godot
├── scenes/testing/empty.tscn
├── tests/integration/startup_check.sh
├── docs/phase_reports/
├── assets/
├── resources/
└── scripts/
```

## Movement and networking plan

Movement will be represented as deterministic input commands and a shared simulation path. The client will immediately predict the local command. The server will run the authoritative simulation and periodically send snapshots. The client will replay unacknowledged commands after reconciliation and interpolate other players. This keeps Phase 1 responsive while avoiding a movement implementation that must later be replaced for networking.

## Deferred decisions

- Exact Godot multiplayer API and ENet configuration will be selected during Phase 2 after checking the version-matched documentation.
- Simulation and snapshot rates will start at the values in `AGENTS.md` and be measured during networking tests.
- Faction names, setting and final art direction remain owner decisions.
