# Sample Feature

A complete vertical slice — a **Posts** list read from the Laravel API — walking through every layer: Domain → Data → Presentation → App. The auth feature that ships with the kit is built the same way; read it next to this page.

> `laravel-api-kit` has no `/api/v1/posts` route out of the box, so the generated names below (`listPosts`, `PostResource`) are what such a route would produce, not code in this repository.

## 0. API (the route and its description)

Add the route on the server — a controller returning `$this->success(PostResource::collection($posts))` — then export the API's description and regenerate the client:

```bash
# in the Laravel app
php artisan scramble:export --path=openapi.json

# in this repository
make api-client SPEC=../laravel-api-kit/openapi.json
```

`Data/Network/Generated` now has the operation and its types. Nothing about the response is written by hand from here on.

## 1. Domain (pure, no frameworks)

`Domain/Models/Post.swift`

```swift
struct Post: Equatable, Sendable {
    let id: Int
    let title: String
}
```

`Domain/RepositoryProtocols/PostRepository.swift`

```swift
protocol PostRepository: Sendable {
    func fetchPosts() async throws -> [Post]
}
```

`Domain/UseCases/FetchPostsUseCase.swift`

```swift
struct FetchPostsUseCase {
    let repository: any PostRepository

    func execute() async throws -> [Post] {
        try await repository.fetchPosts()
    }
}
```

## 2. Data (implements the Domain protocols)

### Mapper

The generated `Components.Schemas.PostResource` stays in `Data`; the rest of the app gets the Domain model.

`Data/Mappers/PostMapper.swift`

```swift
enum PostMapper {
    static func map(_ resource: Components.Schemas.PostResource) -> Post {
        Post(id: resource.id, title: resource.title)
    }
}
```

### Repository implementation

The request goes through `LaravelAPI.endpoints`, the generated client. It runs on the app's one [Laravel Mobile Kit](https://github.com/laravel-mobile-kit/swift-sdk) client, which already carries the session token, so there is nothing to add for an authenticated route — and a `401` ends the session for the whole app.

Every response the API documents is a case of the result. The compiler will not let one go unhandled, and it will point here when the API adds another.

`Data/Repositories/PostRepositoryImpl.swift`

```swift
@MainActor
final class PostRepositoryImpl: PostRepository {
    private let api: LaravelAPI

    init(api: LaravelAPI) {
        self.api = api
    }

    func fetchPosts() async throws -> [Post] {
        await api.prepare()
        do {
            switch try await api.endpoints.listPosts() {
            case let .ok(response):
                return try response.body.json.data.map(PostMapper.map)

            case .unauthorized:
                throw AppError.sessionExpired

            case let .tooManyRequests(response):
                throw ErrorMapper.map(response)

            case .undocumented:
                throw AppError.unexpected
            }
        } catch {
            throw ErrorMapper.map(error)   // the UI only ever sees AppError
        }
    }
}
```

`AuthRepositoryImpl` is the working version of this, including requests with a body and `422` validation errors.

## 3. Presentation (SwiftUI)

`Presentation/Screens/Posts/PostsScreen.swift`

```swift
import SwiftUI

struct PostsScreen: View {
    let fetchPosts: FetchPostsUseCase

    @State private var posts: [Post] = []
    @State private var failure: String?

    var body: some View {
        List(posts, id: \.id) { post in
            Text(post.title)
        }
        .overlay {
            if let failure {
                Text(failure).foregroundStyle(.secondary)
            }
        }
        .task {
            do {
                posts = try await fetchPosts.execute()
            } catch is CancellationError {
                // view disappeared — ignore
            } catch {
                failure = (error as? AppError ?? .unexpected).userMessage
            }
        }
    }
}
```

A screen with a form or more state gets a view model next to it, as `LoginScreen` / `LoginViewModel` do.

## 4. App (composition root)

In `App/AppContainer.swift`, build the repository from the shared `api` and add the use case to `AppDependencies` (declared in `Presentation/Navigation/AppDependencies.swift`):

```swift
private lazy var postRepository: any PostRepository = PostRepositoryImpl(api: api)

lazy var dependencies = AppDependencies(
    // …
    fetchPosts: FetchPostsUseCase(repository: postRepository)
)
```

`RootScreen` receives `dependencies` and hands each screen the use cases it needs:

```swift
PostsScreen(fetchPosts: dependencies.fetchPosts)
```

## Notes

- **Navigation:** to push this screen, add a case to a route enum and present it via [NaviStack](https://github.com/konotori/NaviStack) (`router.push(.posts)`), as `Presentation/Navigation/AuthFlowView.swift` does for the signed-out flow.
- **Logging:** requests are already logged by the client's middleware; log anything else with [LogPipe](https://github.com/konotori/LogPipe) (`Log.network.info("Fetched posts", context: ["count": posts.count])`).
- **Testing:** because the use case depends on the `PostRepository` *protocol*, you can unit-test it with a stub repository — no networking required. `LaravelStarterKitTests/Support/StubAuthRepository.swift` is the pattern.
