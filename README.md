# Glitterbox ✨

A profile platform as customisable as a 2006 MySpace page, without the 2006 security holes.

It's built in public alongside a blog series on [mrstebo.co.uk](https://www.mrstebo.co.uk/), starting with [Thanks for the Add](https://www.mrstebo.co.uk/myspace-profiles-and-msn-names/). Each post has a matching git tag (`post-1`, `post-2`, …) so you can see the code as it was at the time.

> ⚠️ The **`post-3-vulnerable`** tag is deliberately insecure. It accompanies the post *We Forgot to Block Something* and exists only to show why a blocklist is the wrong way to allow HTML. The `post-3` tag fixes it. Don't run `post-3-vulnerable` anywhere that matters.

**Stack:** Rails 8.1, Ruby 4.0, [Inertia Rails](https://inertia-rails.dev) with Vue 3 and TypeScript, Vite and SQLite.

## Running it

All you need is Docker. Everything runs in containers through `bin/box`, which works like Laravel Sail's `./vendor/bin/sail`:

```sh
bin/box setup     # install gems and packages, and prepare the database
bin/box up        # start Rails and Vite (add -d to run in the background)
```

Then open http://glitterbox.localhost:3000. Profiles live on their own host, at `http://<username>.glitterbox-profiles.localhost:3000` (browsers send any `*.localhost` address to your machine, so there's nothing to set up).

| Command | What it does |
| --- | --- |
| `bin/box up` / `bin/box down` | Start or stop everything |
| `bin/box rails <args>` | Any Rails command, e.g. `bin/box rails g model Song` |
| `bin/box test` | Run the unit and integration tests |
| `bin/box rails test:system` | Run the browser tests (Chrome runs in the `selenium` container) |
| `bin/box shell` | A shell inside the app container |
| `bin/box <anything>` | Any other command, e.g. `bin/box npm run check` |

`bin/box` uses the running app container if there is one, and a throwaway one if not. You can also open the project in VS Code as a dev container, which uses the same `compose.yaml`.

## How it's put together

- **The app** (sign up, sign in, the profile editor) is Inertia + Vue, in `app/frontend/pages`.
- **Public profiles** are plain Rails views on their own host (`<username>.glitterbox-profiles.localhost`), with no app cookies, no JavaScript and a strict Content Security Policy. The editor's live preview is the real profile page, from `preview.glitterbox-profiles.localhost`, in a sandboxed iframe.
