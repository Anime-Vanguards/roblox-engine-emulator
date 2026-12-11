# Security policy

## Reporting a vulnerability

Report security vulnerabilities privately via GitHub's **Security** tab by clicking **Report a vulnerability** ([direct link](https://github.com/Anime-Vanguards/r-engine/security/advisories/new)). Only maintainers can view these reports.

Do not open public issues, pull requests, or discussions for security problems.

Include what you found, reproduction steps, the commit hash tested, and potential impact. A maintainer will reply within a week and keep you updated until resolved. We will credit you in the advisory unless you prefer to stay anonymous.

## Supported versions

Security fixes apply only to the latest commit on `main`. There are no long-term release branches.

## Scope

**In scope:** Code, build scripts, and CI workflows in this repository, including:
- Crafted models, places, scripts, or meshes causing arbitrary code execution outside the Luau sandbox, path traversal outside output folders, or unintended file reads.
- Cross-site or remote access to `r-engine serve`.
- Credential or token leakage.

**Out of scope:** The Roblox platform, Roblox accounts or experiences, and already-public vulnerabilities in third-party dependencies (report those upstream).

## Credentials and local listeners

- **No built-in credentials or script networking:** `r-engine` never reads Roblox cookies, tokens, or keys, Luau script HTTP requests are disabled, and the scripts a run executes get no sockets of their own.
- **Host calls (`Context.HostCall`):** `r-engine` opens a connection only when the program that starts `r-engine run` or `r-engine record` sets `R_ENGINE_HOST_CALL` and `R_ENGINE_HOST_TOKEN`: one TCP connection, on a harness's first `Context.HostCall`, to the address `R_ENGINE_HOST_CALL` names, which must be a numeric loopback address and a port, in one of two forms: `127.x.y.z:<port>` or `[::1]:<port>` (a host name, `0.0.0.0`, any other address, a scope or a port with leading zeros fails the command at its start without quoting the value, and nothing is looked up). `r-engine` never listens for it, and never dials it again: once that connection fails or is lost, every later call raises, since nothing proves a later listener on the port is the host. It sends the token first, so the host knows the connection comes from the `r-engine` it started, then the harness's requests, one frame each way per call, each at most 64 MiB; a reply goes to the harness alone.

  Game scripts never get the call: the harness's own modules (the harness and those mounted under it, wherever they are moved, and their clones) are its alone, so game code that requires one gets a copy of its own, not the harness's values (but for a require it schedules on the harness's thread: below); the harness's `Prepare` and `Run` are held as it loads, so nothing can redirect its Context to a function of its own; what r-engine dispatches for the harness (its entries, the threads it spawns, its handlers and callbacks the engine fires) runs on the harness's threads, never a game thread, except `Context.OnRequest`'s handler for a game script's request, which runs on the requesting game thread at identity 2 (on a Studio VM thread of its own at identities 4 and 5); game code never obtains nor sets the environment of the harness's code (`getfenv` answers game code its own instead, `setfenv` refuses, `loadstring` gives game code its caller's); and which VM or realm code belongs to is read only from environments the engine made, so no script can claim one.

  What a harness hands game code itself is its own choice, and a grant: keep `Context` and `HostCall` in locals and private upvalues, never in globals, `_G`, `shared` or anything game code can require or be handed, and treat any function given to game code that reaches the host as giving game code the host. Never call a function game code hands the harness, engine builtins included: called by the harness, `require`, `loadstring` or `getfenv` act as the harness's code would. A require that game code schedules on the harness's thread (from a game function the harness calls directly, `task.spawn(require, Module)` or `coroutine.wrap(require)(Module)`) is required as the harness's and returns the harness's live module values to game code. A direct call the harness makes to a game function runs on the harness's stack and thread, where `debug.info` shows the callee the calling function, and a require the callee schedules there is the harness's; at identity 2 a handler the harness sets with `Context.OnRequest` runs on the game thread that makes the request, where, while it yields, game code can find the handler function. A function game code finds or is handed can be called and does what it does with what it captured, so keep `Context` and `HostCall` in locals or upvalues, never in globals, and out of what a reachable function captures; a game module's initialization and the game's event and callback handlers run on coroutines of their own ([docs/cli.md](docs/cli.md#talking-to-the-program-that-started-the-run-contexthostcall)).

  `r-engine` takes both variables out of its environment as it starts, so no process it starts and no script sees them, and it writes the token nowhere (no log, error, summary, recording or profile); the process's memory holds it while it runs. The host is the program that started the run and is trusted as such: listen before starting `r-engine` and keep the listener until it exits, so no other local process can take the port, and use a new random token for each run.
- **External asset worker:** Downloads of manifest bundles and animations are optional and run through the executable that `R_ENGINE_ASSET_WORKER` names. That worker handles any authentication itself; `r-engine` only sends JSON requests over stdin and never sees credentials.
- **Local service (`r-engine serve`):** Binds to `127.0.0.1` only. A request needs `X-R-Engine: 1` and a local `Host`, which keep web pages out, and an `X-R-Engine-Token` proof made from this account's service token (`<state dir>/services/service.token`, readable by this account alone), which keeps out other programs and accounts that can reach the port but not read the file. The proof is an HMAC of the service's port and nonce, so it is good for that one service and the token itself is never sent ([docs/cli.md](docs/cli.md#the-warm-service-r-engine-serve----service)). A program running as your own account can read the token, as it can read your other files.

Never paste a cookie, token, or key into an issue, PR, or log. If you accidentally expose a `.ROBLOSECURITY` cookie, immediately sign out of all sessions in your Roblox account settings to invalidate it, then let us know so we can delete the post.
