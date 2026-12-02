# Sample Feature

A complete vertical slice — a **Posts** list read from the Laravel API — walking through every layer: Domain → Data → Presentation → App. The auth feature that ships with the kit is built the same way; read it next to this page.

> `laravel-api-kit` has no `/api/v1/posts` route out of the box. Add one on the server (a controller returning `$this->success(PostResource::collection($posts))`) or point the example at a route you have.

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

### DTOs

`Data/Network/DTO/Response/PostResponseDTO.swift`

```swift
struct PostResponseDTO: Decodable, Sendable {
    let id: Int
    let title: String
}
```

`laravel-api-kit` wraps every payload as `{"success": …, "message": …, "data": …}`, so one generic DTO unwraps it for every endpoint:

`Data/Network/DTO/Response/EnvelopeDTO.swift`

```swift
struct EnvelopeDTO<Payload: Decodable & Sendable>: Decodable, Sendable {
    let data: Payload
}
```

### Mapper

`Data/Mappers/PostMapper.swift`

```swift
enum PostMapper {
    static func map(_ dto: PostResponseDTO) -> Post {
        Post(id: dto.id, title: dto.title)
    }
}
```

### Repository implementation

The request goes through `LaravelAPI.client`, the one [Laravel Mobile Kit](https://github.com/laravel-mobile-kit/swift-sdk) client of the app. It already carries the session token, so there is nothing to add for an authenticated route — and a `401` ends the session for the whole app.

`Data/Repositories/PostRepositoryImpl.swift`

```swift
import LaravelMobileKit

@MainActor
final class PostRepositoryImpl: PostRepository {
    private let api: LaravelAPI

    init(api: LaravelAPI) {
        self.api = api
    }

    func fetchPosts() async throws -> [Post] {
        await api.prepare()
        do {
            let response: EnvelopeDTO<[PostResponseDTO]> = try await api.client.get("/api/v1/posts")
            return response.data.map(PostMapper.map)
        } catch {
            throw ErrorMapper.map(error)   // the UI only ever sees AppError
        }
    }
}
```

For a paginated route, ask for a page instead — `let page: Page<PostResponseDTO> = try await api.client.page("/api/v1/posts")` — see the kit's [Pagination](https://github.com/laravel-mobile-kit/swift-sdk/blob/main/Documentation/PAGINATION.md) guide.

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
