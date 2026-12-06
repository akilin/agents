# Reproducing in the browser

Use Playwright CLI (`playwright-cli`). If it's missing, the devcontainer setup needs `npm install -g @playwright/cli@latest`, then `playwright-cli install-browser`.

`playwright-cli --help` lists the commands. The main ones: `open <url>`, `snapshot` (the page with element refs), `click <target>`, `fill <target> <text>`, `console`, `requests`, `response-body <index>`. Use the dev server, so stack traces point at source.

## Reproduce

Open the browser the report names with `--browser`: `chromium`, `firefox`, or `webkit` for Safari. If it names none, use `chromium`. For a phone, also add `--device`, e.g. `--device="iPhone 15"`. Chromium has no proprietary media codecs or DRM: if the bug involves video, audio or protected content and doesn't happen, say so and ask.

Follow the report's steps up to the action that triggers the bug. That point is the one-click state. Take the action and capture the symptom: the page, the console and the requests.

## Which side?

Look at the requests around the failure. A failed or wrong response means the backend: save the request (method, URL, body, headers that matter) and the response, then read the backend's stack file. If every response is correct, it's the frontend: save the responses, because the lower tests replay them.

## Write the setup script

Write `repro-<short-name>.sh` at the repo root. It rebuilds the one-click state from scratch, so the developer can see the bug again later:

1. Check that the app answers. If it doesn't, print the start command from step 2 and exit.
2. Create the data through the app's API with `curl`. Go to the database directly only for state the API can't create, and say why in the report. Give every name a unique suffix per run, e.g. `repro-user-$(date +%s)`, so data from earlier runs never gets in the way.
3. Log in and open the page with `playwright-cli` in a named session, e.g. `-s=repro-<short-name>`, with the same `--browser` and `--device` as above. Use selectors (`'#email'`, `'role=button[name="Log in"]'`), not snapshot refs: refs can change between runs.
4. Print the login, the one action and what the user should see.
5. Start the dashboard: `playwright-cli show --port=<port> --host=127.0.0.1`. It keeps running until Ctrl+C. Keep `--host=127.0.0.1`: without it the dashboard listens only on IPv6 localhost, and VS Code's port forwarding can't reach it from a devcontainer.

If logging in needs a real account, read it from environment variables. Never write credentials in the script.

### Direct database access
- Use the database's CLI (`psql` for PostgreSQL, `sqlcmd` for SQL Server, `mysql` for MySQL) and connect over the network, the way the app does. If the project has SQL seed scripts, run those through it.
- The local connection details are in the project's dev config: e.g. `appsettings.{Development/Local}.json`, `.env` files, environment variables or the devcontainer's compose file.
- If the connection details aren't available, stop and tell the user what's missing.
- The script takes the connection details from the client's own environment variables (`PG*` for `psql`, `SQLCMD*` for `sqlcmd`). It checks for the client with `command -v` and for the variables. If either is missing, it says what's missing, and where to find the values in the project's dev config, and exits.
- Before writing anything, the script checks that the host is local (`localhost`, `127.0.0.1` or a service name from the devcontainer's compose file) and refuses otherwise.
- Insert only what the API can't create. Link it to the records the API created, use the same unique suffix, and fill required columns and foreign keys the way real data has them, so the insert itself doesn't cause the bug.

Check the script: run it, take the one action in its session and confirm the user's symptom. Then run it again, in the background, so the session you hand over is fresh and one click from the bug.

The dashboard shows the page and takes clicks, but has no console or DevTools. If the symptom shows only in the console, the script's instructions say so and tell the user to run `playwright-cli -s=<session> console` after the click.

Delete the `.playwright-cli/` folder the CLI writes snapshots to. To stop, press Ctrl+C in the script's terminal (or stop its process) and run `playwright-cli -s=<session> close`.
