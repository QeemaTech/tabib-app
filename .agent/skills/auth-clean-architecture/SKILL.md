---
name: auth-clean-architecture
description: >-
  Implements feature auth (and similar APIs) using the project's clean-architecture
  stack: ApiConstant → ApiClient → models → datasource → mapper/entity → repo →
  Cubit viewmodel → view. Use when adding login/signup, new auth endpoints, or
  mirroring delivery_flow/auth for restaurant or other features.
disable-model-invocation: false
---

# Auth Clean Architecture

Canonical reference: **delivery login** under `lib/feature/delivery_flow/auth/`.
Shared login UI lives in `lib/feature/shared_ui/auth/` and calls flow repos by role.

Also follow `.cursor/rules/data-api.mdc` and `.cursor/rules/multi-role-flows.mdc`.

## Layer order (always top-down)

1. **ApiConstant** — path string only  
2. **ApiClient** — Retrofit `@POST` + `@Body` model  
3. **Request / Response models** — `json_serializable`, commit `*.g.dart`  
4. **Remote datasource** — abstract + `@LazySingleton` impl wrapping `executeApi`  
5. **Entity** — domain-only, no JSON  
6. **Mapper** — `Model.toEntity()` extension  
7. **Repo** — abstract domain + impl: call DS → cache if needed → map → `Result<Entity>`  
8. **ViewModel** — `@injectable` Cubit; emit `BaseState`; switch on `Success`/`Failure`  
9. **View / Form** — `BlocListener` for nav/toast; `BlocBuilder` for loading  

Do **not** skip layers. Do **not** call `ApiClient` from ViewModel/Repo.

## Folder layout

```
lib/feature/{flow}/auth/
  data/
    data_source/          abstract + *_impl.dart
    models/request/       *_request.dart (+ .g.dart)
    models/response/      *_response.dart (+ .g.dart)
    mapper/               *_mapper.dart  # toEntity()
    repo/                 *_repo_impl.dart
  domain/
    entities/             *_entity.dart
    repo/                 *_repo.dart    # abstract interface
  presentation/           # flow-specific; shared login UI → shared_ui/
```

Legacy auth files may still sit flat under `data/models/`; **new** models use `request/` + `response/`.
Follow always-apply `.cursor/rules/cursor.mdc` (feature scaffold).

Shared login: `lib/feature/shared_ui/auth/presentation/`  
(`login_view`, `login_form`, `login_view_model`, `login_state`).

## Contracts

| Layer | Returns | Notes |
|-------|---------|--------|
| ApiClient | raw model (`Future<LoginDeliveryResponse>`) | Retrofit only |
| DataSource | `Result<Model>` | Always via `executeApi(() => apiClient...)` |
| Repo | `Result<Entity>` | Map + side effects (token cache) |
| ViewModel | emits `BaseState<Entity>` | Never holds Dio/models |

- Catch errors only at DS via `executeApi` → `Failure(message)`.
- Never leak `Dio` / `DioException` past data.
- DI: `@LazySingleton(as: Abstract)` for DS + Repo; `@injectable` for Cubit.
- Register Cubit at route: `BlocProvider(create: (_) => getIt<LoginViewModel>())`.

## Delivery login call chain

```
RoleChoiceView (UserRole.delivery)
  → LoginView(role) + LoginForm
    → LoginViewModel.login(identifier, password, isDelivery: true)
      → DeliveryRepo.loginDelivery
        → RemoteAuthDeliveryDataSource.loginDelivery
          → executeApi → ApiClient.loginDelivery(LoginRequest)
            POST ApiConstant.loginDelivery ('drivers/login')
        ← Result<LoginDeliveryResponse>
      → cache token/refresh/role → LoginDeliveryResponse.toEntity()
        ← Result<LoginResponseEntity>
    → emit BaseState.loaded / .error
  → on loaded: toast + pushNamedAndRemoveUntil(deliveryShellView)
```

## Checklist for a new auth endpoint

Copy delivery login; rename for the flow/feature:

- [ ] `ApiConstant` path
- [ ] `ApiClient` method + request/response types
- [ ] Request + response models + `build_runner`
- [ ] Abstract DS method + impl with `executeApi`
- [ ] Entity fields the UI/domain needs (trim JSON noise)
- [ ] `toEntity()` mapper
- [ ] Abstract repo + impl (`Result` switch, cache if auth)
- [ ] Cubit method: loading → repo → Success/Failure emit
- [ ] View: listener (nav/toast) + builder (loading)
- [ ] No cross-imports `delivery_flow` ↔ `restaurant_flow`

## Shared vs flow-specific

- **Shared UI + shared Cubit** when one screen serves both roles (login).
- Cubit may depend on **both** `DeliveryRepo` and `RestaurantRepo`; branch by `UserRole` / `isDelivery`.
- Keep models/DS/repo **inside each flow**; do not share data layers across flows.
- Signup / flow-only screens stay under `{flow}/auth/presentation/`.

## Core helpers (reuse, don't duplicate)

| Need | Where |
|------|--------|
| Paths | `core/api/api_constant.dart` |
| Retrofit | `core/api/api_client.dart` |
| `Result` / `executeApi` | `core/error_handling/` |
| `BaseState` | `core/base_state/base_state.dart` |
| Tokens / role keys | `core/cache_helper/` |
| DI | `getIt` + injectable annotations |
| Role enum | `core/enums/user_role.dart` (`DRIVER` / `RESTAURANT`) |

## Detailed map

See [reference.md](reference.md) for file paths and responsibilities of the delivery login stack.
