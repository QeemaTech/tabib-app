# Delivery login — file map

## Navigation

| Step | File | Role |
|------|------|------|
| Choose role | `lib/feature/shared_ui/auth/presentation/views/role_choice_view.dart` | Pushes `loginView` with `UserRole` |
| Login screen | `lib/feature/shared_ui/auth/presentation/views/login_view.dart` | `BlocListener` → toast + shell route |
| Form | `lib/feature/shared_ui/auth/presentation/widgets/login_form.dart` | Validates; calls `onLogin` |
| Route + DI | `lib/core/route_manager/route_generator.dart` | `BlocProvider` → `getIt<LoginViewModel>()` |

## Presentation

| File | Responsibility |
|------|----------------|
| `shared_ui/.../login_view_model.dart` | Cubit; `deliveryRepo` vs `restaurantRepo` by `isDelivery` |
| `shared_ui/.../login_state.dart` | `BaseState<LoginResponseEntity>` + restaurant twin |

## Domain (delivery)

| File | Responsibility |
|------|----------------|
| `delivery_flow/auth/domain/repo/delivery_repo.dart` | `Future<Result<LoginResponseEntity>> loginDelivery(...)` |
| `delivery_flow/auth/domain/entities/login_response_entity.dart` | `accessToken`, `refreshToken`, `UserRole` |

## Data (delivery)

| File | Responsibility |
|------|----------------|
| `data/repo/delivery_repo_impl.dart` | DS call → cache tokens/role → `toEntity()` |
| `data/data_source/remote_auth_delivery_data_source.dart` | Abstract DS |
| `data/data_source/remote_auth_data_source_impl.dart` | `executeApi` + `ApiClient` |
| `data/mapper/auth_mapper.dart` | `LoginDeliveryResponse` → `LoginResponseEntity` |
| `data/models/login_request.dart` | Body: `identifier`, `password` |
| `data/models/login_delivery_response.dart` | API envelope + `Data` |
| `data/models/user_response.dart` | Nested `User` / `Roles` |

## API / core

| File | Responsibility |
|------|----------------|
| `core/api/api_constant.dart` | `loginDelivery = 'drivers/login'` |
| `core/api/api_client.dart` | `@POST` `loginDelivery({@Body() LoginRequest})` |
| `core/error_handling/execute_api.dart` | try/catch → `Success` / `Failure` |
| `core/error_handling/result.dart` | Sealed `Result<T>` |
| `core/base_state/base_state.dart` | init / loading / loaded / error |
| `core/cache_helper/` | Secure token + `userRole` after login |
| `core/enums/user_role.dart` | `delivery` ↔ `DRIVER`, `restaurant` ↔ `RESTAURANT` |

## Repo cache side effects (auth only)

On successful delivery login, `DeliveryRepoImpl` stores:

- `LocalKeys.token` ← `accessToken` (secured)
- `LocalKeys.refreshToken` ← `refreshToken` (secured)
- `LocalKeys.userRole` ← first role `type` string

## Anti-patterns

- Calling `ApiClient` from Cubit or View
- Returning models from domain repo
- Putting JSON annotations on entities
- Importing `restaurant_flow` from `delivery_flow` data/domain (shared Cubit may depend on both **repos** only)
- Raw `Dio` outside `ApiClient` / DI setup
