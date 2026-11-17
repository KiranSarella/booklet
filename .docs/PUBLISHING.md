# Publishing and community contributions

Status: proposed development specification; no publishing implementation is implied.
Updated: 2026-11-15.

## Purpose and authority

This document captures the publishing discussion and provides a reference for AI
agents implementing it. Product intent is agreed; technical contracts below are
proposed defaults to validate against the repository before implementation.
Do not interpret this document as a request to implement every phase at once.

Booklet will let authors publish learning resources, readers download and update
offline copies, and contributors suggest reviewed improvements. Intended users
include teachers, students, universities, authors, and researchers. Indian Knowledge
Systems (IKS) is a possible pilot audience, not an exclusive product category.

The core promise: start a subject booklet, let a community improve it, and publish
reviewed editions that readers can keep offline.

`.docs/CONSTITUTION.md` currently says “No third-party network calls.” This proposal
introduces explicit, optional publishing connections to a configured backend and
media storage. Before implementing networking, reconcile that rule explicitly in
the project documentation; preserve offline editing and avoid unrelated network
services. This document does not silently replace the constitution.

## Current implementation baseline

- The application uses Flutter/Dart. Desktop editing and an Android read-only
  reader exist; contribution editing on Android is not an assumed capability.
- `lib/storage/booklet_archive.dart` saves a ZIP-based `.booklet` container and
  opens it into a private workspace. Its manifest is `content.json`; archives have
  an existing 2 GiB expanded-size limit and path validation.
- `lib/business/booklet_asset.dart` models assets using `id`, `name`, `path`, optional
  thumbnail and embed information. It recognizes HTTP(S) paths. This alone does
  not establish a verified offline media cache or a publishing manifest.
- Existing local files, legacy package imports, and ordinary offline saves must
  remain usable. Inspect the current serializers before extending the format.

## Product rules

1. Local authoring and reading do not require an account or a running server.
2. Public discovery, reading, and downloading do not require a reader account.
3. Publishing, submitting contributions, and reviewing require authentication.
4. Published editions are immutable. Draft edits do not change readers' copies.
5. Accepting a contribution changes the working draft; publishing is a separate action.
6. Reader updates are one-way publication updates, not collaborative merging of
   personal edits. “Make my own copy” is a separate action.
7. Personal notes, highlights, and reading progress remain separate from published
   content. They are private and must never enter uploads implicitly.
8. Multiple maintainers can share responsibility for a booklet.
9. Downloaded media is offline-ready only after a complete, verified download.
10. Public contributions require review; contributors cannot publish by default.

## Architecture

```text
Flutter editor / reader                 Web frontend
           \                            /
            -------- Backend API -------
                       /       \
                  Database   Storage adapter
                                /       \
                         Local folder   Object storage
```

### Flutter frontend

- Account connection and configured server address.
- Publish metadata, release notes, and upload progress.
- Download/open a published booklet, retain its origin, check for updates.
- Display installed and latest editions; let readers keep an older edition.
- Create contributions offline and submit when connected.
- Resolve assets to embedded files or verified local downloads.
- Show media size, download state, retry, “Download all media,” and “Keep offline.”

### Web frontend

- Public catalog with topic keywords, language, author, and search.
- Stable booklet landing page, description, license, editions, and download.
- A basic browser preview; unsupported components must have an explicit fallback.
  Full interactive rendering parity can follow later.
- Authenticated publisher dashboard and contribution review screens.
- Text differences and before/after previews for structured components.
- Contribution discussion, review outcomes, and contributor credits.

The name `booklets.co.in` is an example from the discussion. No domain ownership,
availability, or deployment is assumed.

### Backend

- Authenticate users and enforce booklet-scoped roles on every mutation.
- Manage metadata, maintainers, drafts, contributions, and immutable releases.
- Validate document formats, component references, and uploaded media.
- Coordinate upload finalization, release publication, and authorized downloads.
- Return current release metadata and durable asset identities.
- Keep review and release history. Do not trust client-supplied ownership claims.

Start with one backend service, one database, and one storage adapter. Backend
language, database engine, web framework, and cloud provider are not yet selected.
A Git-style workflow does not require Git as the storage engine.

### Local development and cloud deployment

The basic MVP must run locally without paid services: local frontend, backend,
database, and a backend-served media directory. Document startup, migrations,
sample accounts, and sample data when these components are implemented.

The storage interface should support both a local filesystem and later object
storage. Use the same API contracts locally and when hosted. A tablet needs a
reachable development-machine address; its `localhost` is the tablet itself.

Public access requires a reachable host. A managed cloud is convenient, while a
university could self-host. Public storage, backups, and bandwidth can incur costs;
free local development is not a promise of unlimited free hosting.

## Roles and ownership

| Role | Capabilities |
| --- | --- |
| Anonymous reader | Browse public content and download releases/media |
| Contributor | Submit suggestions and discuss their contributions |
| Maintainer | Review contributions, edit drafts, publish releases |
| Owner | Maintainer capabilities plus manage maintainers and ownership |

Begin with public booklets. Private classes, institutional access controls, and
specialist reviewer roles are later extensions. Preserve authorship and contribution
credit even if a maintainer leaves. Record an explicit content license; the app's
GPL license does not automatically license uploaded educational material.

## Publishing and reader updates

1. An author works locally, then supplies title, description, language, topics,
   attribution, and content license.
2. The backend creates a permanent booklet ID. URLs/slugs can change without
   changing that identity.
3. The client stages a publication package and media uploads. Exclude personal
   annotations, editing history, deleted items, and private snapshots by default;
   do not blindly upload the entire existing editing archive.
4. The backend validates staged files, hashes, required assets, and permissions.
5. Publishing commits an immutable release and advances the latest-release pointer
   only after every required artifact is ready. Failed uploads remain unpublished.
6. Readers download a release and record its server origin, booklet ID, release ID,
   format version, and integrity information.
7. Update checks offer a newer edition and release notes. Installation uses a
   temporary workspace/file and preserves the last usable copy until success.

Start with full booklet downloads. Incremental release downloads can follow if
real sizes justify them. Keep old editions selectable, including for semester use
and citations. An offline or unavailable server must not prevent opening a local copy.

Stable page and component IDs are required for annotation attachment and change
comparison. If an anchor is deleted or substantially rewritten, retain the note
with its original excerpt and edition and mark it unresolved; never silently
reattach it to unrelated content. Cross-device note synchronization is out of scope.

## Contributions: Git-style review

Use “Suggest a change” and “Review contributions” in the UI.

1. A contributor starts from an identified release and edits a separate local copy.
2. The submission includes its base release, target page/component IDs, proposed
   changes, explanation, and optional supporting sources.
3. Uploaded contribution media is staged and is not public release media yet.
4. Maintainers inspect differences, discuss, request changes, accept, or reject.
5. Acceptance applies a validated change to the draft, recording credit and review.
6. Maintainers publish a new edition separately when ready.

Proposed states: `open`, `changes_requested`, `accepted`, `rejected`, `withdrawn`.
Store a contribution revision so reviews refer to the exact proposal reviewed.
Submission retries must not create duplicate contributions.

Acceptance must check both the base content and current draft revision. A proposal
can be stale even when its base release is still the latest published edition.
For the first version, conflicting changes require manual revision and review;
do not automatically merge simultaneous edits to drawings, tables, or page order.
An atomic revision check must prevent two approvals overwriting each other.

Begin with replacing one text component or reporting an issue. Multi-component
changes, new chapters, specialist approvals, and independently maintained forks
can follow. Preserve existing text-component invariants during validation.

## Media storage and offline availability

### Storage modes

| Mode | Behavior |
| --- | --- |
| Embedded | Small/essential assets travel inside the `.booklet` archive |
| Download on use | Large assets are fetched on first open and cached locally |
| Keep offline | Reader explicitly pins downloads against automatic eviction |

Opening an uncached asset while offline displays its unavailable state and size,
without pretending it is downloaded. Offer a whole-booklet media inventory and
“Download all media” with required size and available-space checks.

### Asset manifest and location resolution

Store an asset manifest alongside release content. The following is a conceptual
contract, not a replacement for today's `BookletAsset` serializer:

```json
{
  "assetId": "lecture-01-v2",
  "storageMode": "remote",
  "objectKey": "booklets/example/assets/lecture-01-v2.mp4",
  "sizeBytes": 85000000,
  "sha256": "<64 hexadecimal characters>",
  "mimeType": "video/mp4"
}
```

The publication origin plus booklet/release identity lets the backend resolve a
media ID to a download URL. Store durable object keys rather than expiring signed
URLs. A publisher's storage base path can be a backend configuration detail;
credentials and privileged paths must never be embedded in a booklet.

- Use platform-managed storage for the MVP, partitioned by publisher/booklet.
- Publisher-owned cloud accounts are a later option requiring provider adapters,
  permission handling, availability policies, and expired-link recovery.
- Upload through the authenticated backend initially; direct temporary upload URLs
  can be added behind the same storage abstraction.
- Keep changed assets immutable under new IDs/keys. Retain assets referenced by
  supported old editions; never replace an old edition's video in place.
- Validate size and hash server-side before finalization. A checksum verifies byte
  integrity, not authorship; authenticated server transport establishes origin.
- Third-party video embeds are links, not guaranteed downloadable assets. Show
  them as online-only unless an authorized downloadable file is supplied.

### Download/cache lifecycle

Use states such as `not_downloaded`, `downloading`, `available`, and `failed`.
Track pinned status separately. Download to a temporary file, verify size/hash,
then atomically mark it available. Handle cancellation, disk exhaustion, broken
connections, and retry. If implementing resume, validate the object identity and
range response before appending; otherwise safely restart the download.

Cache keys must distinguish origin and immutable asset version/hash. Keep media
outside the editing workspace so reopening an archive does not discard downloads.
Clear temporary cache separately from pinned offline assets. Sharing a downloaded
booklet file does not automatically include its external cache; an explicit
“Export with downloaded media” can be added later.

## Proposed backend records and API surface

Logical records (implementation names may differ):

- User; Booklet; BookletMembership with owner/maintainer role.
- Draft with a revision token and structured content reference.
- Release with booklet ID, edition, schema version, release notes, artifact key,
  artifact size/hash, creator, timestamp, and immutable media manifest.
- Asset with immutable key/hash, size, type, uploader, and staging/finalized status.
- Contribution with base release, proposal revision, changes, author, state.
- Review/comment with actor, proposal revision, decision, and timestamp.

Suggested API operations, not a frozen URL contract:

| Area | Operations |
| --- | --- |
| Catalog | Search booklets; fetch public metadata and release history |
| Downloads | Get release manifest/artifact; resolve media download location |
| Publishing | Create booklet; stage uploads; finalize uploads; publish release |
| Contributions | Submit, list, inspect, revise, comment, withdraw |
| Review | Request changes, reject, accept against expected draft revision |
| Ownership | Manage maintainers and transfer ownership |

Define request/response schemas, error codes, pagination, authentication, revision
checks, and idempotency before integrating clients. Publish and accept operations
must be transactional from the client's perspective. Never leave a visible release
pointing at unfinished uploads. Cleanup must not delete accepted or released assets.

## Validation and operational requirements

- Enforce upload and expanded-archive limits, safe paths, and allowed file types.
  Reuse the existing archive protections and validate independently on the server.
- Do not execute uploaded scripts or arbitrary embed HTML in web previews.
  Sanitize rendered content and isolate any supported interactive content.
- Check authorization on each booklet, contribution, and upload mutation. A caller
  must not claim another publisher's storage prefix or attach their staged files.
- Use HTTPS when publicly deployed. Configure browser CORS for approved origins
  and media behavior; do not depend on insecure local-development settings.
- Provide configurable storage/upload limits, abandoned-upload cleanup, backups,
  and a basic way to report abusive or infringing published content before launch.
- If fetching external URLs server-side is introduced, validate destinations and
  redirects to prevent access to internal/private services.

## IKS and educational quality

IKS is a candidate pilot for original texts, transliterations, translations,
pronunciation media, diagrams, and evolving commentary. Support Indic scripts and
language metadata. Record sources, translators, contributors, and permissions.
Keep attributed interpretations distinguishable when contributors disagree;
approval is not evidence that every scholarly or empirical claim is established.
Do not imply institutional endorsement without an actual institutional relationship.

## Delivery phases and acceptance criteria

### Phase 1: local publishing and reader MVP

- Run frontend, backend, database, and storage locally without paid accounts.
- Authenticate a publisher; publish a sample public booklet with metadata/license.
- Browse a landing page and download without reader login.
- Open the downloaded edition offline using existing reader behavior.
- Publish a second edition, check for updates, and install safely.
- Download one large asset on use; reopen it offline; clearly show uncached media
  as unavailable offline. Verify interrupted-download handling and pinned storage.
- Preserve local-only documents and keep private data out of publication packages.

### Phase 2: minimum community contribution workflow

- An authenticated contributor suggests one component correction from an edition.
- A maintainer reviews and accepts it into a draft, then publishes separately.
- Reject stale/conflicting acceptance safely and preserve contributor credit.
- Verify a non-maintainer cannot approve, publish, or access another user's uploads.
- Preserve reader annotations through updates, including unresolved anchors.

### Later

Full browser component parity; richer visual diffs; multi-component/chapter changes;
resumable large uploads/downloads; incremental releases; publisher-owned storage;
institutional/private libraries; independent forks; specialized review workflows;
notifications; payments; recommendations; and cross-device personal-note sync.

## Instructions for implementing agents

1. Read this document and current repository guidance before changing code.
2. Inspect existing storage, IDs, serialization, and platform capabilities rather
   than assuming the conceptual schema above already exists.
3. Keep the current work scoped to a named phase and a reviewable vertical slice.
4. Document chosen stack, schema migrations, API contracts, and local startup
   commands as they become real. Do not introduce a paid dependency for local MVP.
5. Preserve local-first behavior and backward compatibility; network failure must
   not block ordinary local editing or reading.
6. Verify meaningful failure paths: interrupted publish/update/download, conflicting
   approvals, unauthorized writes, and annotations on changed/deleted components.
7. Update this specification when implementation decisions change its assumptions.
