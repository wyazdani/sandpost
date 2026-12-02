<p align="center">
  <img src="logo.png" alt="Sandpost" width="120"/>
</p>

<h1 align="center">Sandpost</h1>

<p align="center">
  <b>A self-hosted SMTP sandbox for developers.</b><br/>
  Catch every email your app sends, read it in a web UI, and fetch it from a REST API — nothing ever leaves your machine.
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue.svg"/></a>
  <img alt="Node" src="https://img.shields.io/badge/node-%E2%89%A518-339933?logo=node.js&logoColor=white"/>
  <img alt="Flutter web" src="https://img.shields.io/badge/UI-Flutter%20web-02569B?logo=flutter&logoColor=white"/>
  <img alt="Docker" src="https://img.shields.io/badge/docker-ready-2496ED?logo=docker&logoColor=white"/>
</p>

<p align="center">
  <img src="docs/screenshot.png" alt="Sandpost web UI showing a caught HTML receipt email" width="860"/>
</p>

<p align="center">
  <img src="docs/preview-mobile.png" alt="The same mail previewed at mobile width" width="860"/>
</p>

## Why Sandpost?

Testing sign-up, password-reset or receipt emails normally means either risking real inboxes or paying for a hosted fake-SMTP service. Sandpost is a single small server you run yourself:

- point your app's SMTP settings at it,
- send mail as usual,
- open <http://localhost:3000> and see exactly what your users would see.

## Features

- **Three SMTP servers at once** — plain (no auth, port 25), implicit TLS (465) and STARTTLS (587). Enable only the ones you need.
- **Faithful HTML rendering** — mail is shown in a locked-down sandboxed frame, so real CSS, tables and `cid:` inline images work, while scripts, forms and redirects in a hostile email stay inert.
- **Responsive preview** — check how a mail looks on **Desktop**, **Tablet (768 px)** and **Mobile (375 px)** with one click. The mail is laid out at the real device width, so `@media` queries and fixed-width tables behave as they would on a phone.
- **Plain-text and source views** — switch between rendered HTML, the text part and the raw HTML.
- **Attachments** — list and download them.
- **Live inbox** — new mail appears within seconds; search, pagination and infinite scroll included.
- **REST API** — list, fetch and delete messages from your integration tests.
- **Zero external services** — Node.js plus flat CSV files in `./data`. No database to install.
- **One login** — the same username and password protect the web UI, the API and the authenticated SMTP servers.

## Quick start (Docker)

```bash
git clone https://github.com/wyazdani/sandpost.git
cd sandpost

# 1. Build the web UI once. It is not stored in the repo.
#    (needs only Docker; no local Flutter install)
./frontend/flutter-docker.sh build web --release

# 2. Start Sandpost
docker compose up --build -d
```

Open <http://localhost:3000> and sign in with `root` / `root`, then send yourself a mail:

```bash
curl --url smtp://localhost:25 \
  --mail-from sender@example.com --mail-rcpt you@example.com \
  --upload-file - <<'EOF'
From: Sender <sender@example.com>
To: you@example.com
Subject: Hello from Sandpost

It works!
EOF
```

> **Change the default credentials** in the `environment:` section of [docker-compose.yml](docker-compose.yml) before running Sandpost anywhere other than your own machine.

Stop it with `docker compose down`.

## Quick start (Node.js)

Requires Node.js 18 or newer.

```bash
git clone https://github.com/wyazdani/sandpost.git
cd sandpost
npm install
./frontend/flutter-docker.sh build web --release   # build the web UI (see above)
```

Create a `.env` file in the project root — when running without Docker there are **no built-in defaults**, so these values are required:

```ini
ADMIN_USERNAME=root
ADMIN_PASSWORD=change-me
ADMIN_PORT=3000

RUN_UNSECURE_SMTP_SERVER=true
UNSECURE_SMTP_PORT=25
RUN_SMTP_SERVER=true
SMTP_PORT=465
RUN_STARTTLS_SERVER=true
STARTTLS_PORT=587

ENABLE_LOGGING=true
MAX_STORED_MESSAGES=1000000
```

Then:

```bash
npm start
```

> Ports below 1024 (25, 465, 587) can need elevated rights on Linux/macOS. Use higher ports, e.g. `UNSECURE_SMTP_PORT=2525`, if binding fails.

## Configuration

All settings are environment variables (a `.env` file, or the `environment:` block in `docker-compose.yml`).

| Variable | Default (Docker) | Description |
| --- | --- | --- |
| `ADMIN_USERNAME` | `root` | Username for the web UI, the API and the authenticated SMTP servers |
| `ADMIN_PASSWORD` | `root` | Matching password |
| `ADMIN_PORT` | `3000` | Port for the web UI and API |
| `RUN_UNSECURE_SMTP_SERVER` | `true` | Enable the plain SMTP server (no authentication) |
| `UNSECURE_SMTP_PORT` | `25` | Port of the plain SMTP server |
| `RUN_SMTP_SERVER` | `true` | Enable the implicit-TLS SMTP server (authentication required) |
| `SMTP_PORT` | `465` | Port of the implicit-TLS server |
| `RUN_STARTTLS_SERVER` | `true` | Enable the STARTTLS SMTP server (authentication required) |
| `STARTTLS_PORT` | `587` | Port of the STARTTLS server |
| `SMTP_KEY_FILE` | _empty_ | Path to a TLS private key (optional — a built-in self-signed certificate is used otherwise) |
| `SMTP_CERT_FILE` | _empty_ | Path to the matching TLS certificate |
| `ENABLE_LOGGING` | `true` | Log server activity and API calls |
| `MAX_STORED_MESSAGES` | `1000000` | Upper limit for stored emails |

Mail and attachments are stored under `./data` (CSV index + files in `data/uploads`). Delete that folder to start from an empty inbox.

## Sending mail to Sandpost

| Server | Port | Auth | TLS |
| --- | --- | --- | --- |
| Plain | 25 | none | none |
| Implicit TLS | 465 | `ADMIN_USERNAME` / `ADMIN_PASSWORD` | yes (self-signed unless you supply a cert) |
| STARTTLS | 587 | `ADMIN_USERNAME` / `ADMIN_PASSWORD` | upgrade with `STARTTLS` |

Because the TLS certificate is self-signed by default, clients must be told not to verify it (shown below). For most local development the plain server on port 25 is the simplest choice.

<details>
<summary><b>Node.js — nodemailer</b></summary>

```javascript
import nodemailer from 'nodemailer';

const transporter = nodemailer.createTransport({
  host: 'localhost',
  port: 25,
  secure: false,
  tls: { rejectUnauthorized: false },
});

await transporter.sendMail({
  from: '"Sender Name" <sender@example.com>',
  to: 'recipient@example.com',
  subject: 'Test email',
  text: 'Hello, this is a test email!',
  html: '<b>Hello, this is a test email!</b>',
});
```

For port 587 add `auth: { user: 'root', pass: 'root' }` and `requireTLS: true`.

</details>

<details>
<summary><b>Python — smtplib</b></summary>

```python
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText

message = MIMEMultipart("alternative")
message["From"] = "Sender Name <sender@example.com>"
message["To"] = "recipient@example.com"
message["Subject"] = "Test email"
message.attach(MIMEText("Hello, this is a test email!", "plain"))
message.attach(MIMEText("<b>Hello, this is a test email!</b>", "html"))

with smtplib.SMTP("localhost", 25) as server:
    server.sendmail("sender@example.com", "recipient@example.com", message.as_string())
```

</details>

<details>
<summary><b>Ruby — mail gem</b></summary>

```ruby
require 'mail'

Mail.defaults do
  delivery_method :smtp, address: 'localhost', port: 25, enable_starttls_auto: false
end

Mail.deliver do
  from    'Sender Name <sender@example.com>'
  to      'recipient@example.com'
  subject 'Test email'
  text_part { body 'Hello, this is a test email!' }
  html_part do
    content_type 'text/html; charset=UTF-8'
    body '<b>Hello, this is a test email!</b>'
  end
end
```

</details>

<details>
<summary><b>Laravel / PHP — <code>.env</code></b></summary>

```ini
MAIL_MAILER=smtp
MAIL_HOST=localhost
MAIL_PORT=25
MAIL_ENCRYPTION=null
```

</details>

## REST API

The API is served on the same port as the web UI. Every endpoint except `/account/validate` needs HTTP Basic authentication with `ADMIN_USERNAME` / `ADMIN_PASSWORD`.

| Method | Endpoint | Description |
| --- | --- | --- |
| `POST` | `/api/account/validate` | Body `{"username","password"}` → `{"success": true}` |
| `GET` | `/api/messages?page=1&query=&from=` | Newest-first page of messages (30 per page). `query` matches sender, recipients and subject; `from` is an ISO-8601 date |
| `GET` | `/api/messages/new?from=<ISO date>&query=` | Messages received after `from` — used for live polling |
| `GET` | `/api/messages/:id` | Message metadata and its attachment list |
| `GET` | `/api/messages/:id/content` | Parsed headers plus HTML and text bodies |
| `GET` | `/api/attachments/:id/content` | Raw attachment bytes |
| `DELETE` | `/api/messages/:id` | Delete a message |

List responses include a `server_time` value; pass it back as `from` on the next poll to avoid clock-skew problems.

```bash
# list the latest messages
curl -u root:root "http://localhost:3000/api/messages?page=1"

# read one
curl -u root:root "http://localhost:3000/api/messages/<id>/content"
```

A typical integration test sends a mail, then polls `/api/messages?page=1&query=<unique subject>` until it appears and asserts on the content.

## Security notes

Sandpost is a **development tool**, not a mail server.

- Don't expose it to the public internet. The plain SMTP server on port 25 accepts mail from anyone who can reach it.
- Set your own `ADMIN_USERNAME` / `ADMIN_PASSWORD`.
- Caught HTML mail is rendered in a sandboxed frame without script execution, forms or top-level navigation, and a Content-Security-Policy blocks active content. Remote images and CSS referenced by an email are still fetched by your browser, as with any mail client.

## Troubleshooting

- **Port already in use / permission denied** — another program (or a local mail daemon) owns 25, 465 or 587. Stop it, or change the port variables.
- **Error or blank page at `/` (the API still works)** — you skipped the web build step. Run `./frontend/flutter-docker.sh build web --release`.
- **Authentication failed on 465/587** — use the same `ADMIN_USERNAME` / `ADMIN_PASSWORD`, and disable certificate verification in your client (the certificate is self-signed).
- **Nothing starts with `npm start`** — the `.env` file is missing or the `RUN_*` flags are not `true`.
- **Changed `.env` or compose values** — restart the server (`docker compose up -d --force-recreate`).

## Development

```text
index.js            starts the API and the SMTP servers
api/                Express REST API, auth, validation, CSV-backed storage
smtp/               smtp-server instances + incoming-mail parsing (mailparser)
frontend/           Flutter web UI (Provider + go_router)
data/               runtime storage (git-ignored)
```

```bash
# backend
npm install && npm start

# web UI (Flutter 3.44, run in Docker — no local SDK needed)
./frontend/flutter-docker.sh pub get
./frontend/flutter-docker.sh analyze
./frontend/flutter-docker.sh test
./frontend/flutter-docker.sh build web --release
```

If you already have Flutter 3.44 installed you can run the same commands with plain `flutter` from the `frontend/` folder. The server serves whatever is in `frontend/build/web`.

## Alternatives

- [Mailpit](https://github.com/axllent/mailpit)
- [MailHog](https://github.com/mailhog/MailHog)
- [Mailtrap](https://mailtrap.io/fake-smtp-server/) (hosted)

## Contributing

Issues and pull requests are welcome. Please run `flutter analyze` and the Flutter tests for UI changes, and keep changes focused.

## License

[MIT](LICENSE). The original copyright notice is retained in the license file, as the MIT license requires.
