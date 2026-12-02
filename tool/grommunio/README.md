# Local EWS server for integration tests

Exchange Server can't run in Docker, so the integration tests (`test/test_*.dart`)
can run against [grommunio](https://grommunio.com), an open-source mail server
that implements EWS.

```sh
tool/grommunio/setup.sh      # first run builds the images (several minutes, ~4 GB RAM)
```

The script clones [gromox-container](https://github.com/grommunio/gromox-container)
at a pinned commit into `tool/grommunio/.gromox-container`, applies
`gromox-container.patch`, starts the database and core containers and creates
two mailboxes, `alice@ews.test` and `bob@ews.test`, both with the password
`Passw0rd!`. EWS is served at `https://localhost:8443/EWS/Exchange.asmx` with a
self-signed certificate.

Point the tests at it with environment variables:

| Variable | Value |
|---|---|
| `EWS_URL` | `https://localhost:8443/EWS/Exchange.asmx` |
| `EWS_ACCEPT_ANY_CERT` | `1` (trust the self-signed certificate) |
| `USER_NAME`, `USER_PASSWORD` | `alice@ews.test`, `Passw0rd!` |
| `USER_NAME_SECONDARY`, `USER_PASSWORD_SECONDARY` | `bob@ews.test`, `Passw0rd!` |

Stop it with `docker compose down` in `tool/grommunio/.gromox-container`
(add `-v` to delete the mailboxes).

## Patch

`gromox-container.patch` drops `grommunio-chat`, whose arm64 package can't be
installed (unmet glibc dependency), and its supervisor config, which crashes the
container when the package is missing.

## Known differences from Exchange

These integration tests fail against grommunio because the server behaves
differently, not because of the library:

* `test_autodiscovery.dart`: there is no Autodiscover DNS record for `ews.test`.
* `test_trace_logs.dart`: one test expects Exchange's `request-id` header.
* `test_effective_rights.dart`, `test_folder_permissions.dart`: grommunio grants
  different rights and denies access to the shared folder the test expects.
* `test_contacts.dart`: grommunio returns a folder created with the
  `IPF.Contact` class as `ContactsFolder`, and doesn't return some contact
  properties.
* `test_item_crud.dart` (task update): grommunio doesn't return some task
  properties, such as the reminder time.
