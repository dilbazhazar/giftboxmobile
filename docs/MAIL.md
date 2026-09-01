# support@ and legal@ dropgiftbox.com

Two addresses are printed in places we cannot take back: the published privacy
policy, the KVKK notice, the support page, and the note App Review reads. An
address in a legal document that bounces is worse than no address.

They now exist as mailboxes on the server we already run. **What is left is
four DNS records**, and until they are added the addresses still bounce.

## Why this was nearly free

The mail server was already there for another domain, and every expensive part
of running one was already paid for:

| | |
|---|---|
| Server | the same box, `docker-mailserver`, 118 MB of 11.4 GB in use |
| Reverse DNS (PTR) | already `mail.cicekgo.net` — the hardest thing to get from a host, and it is right |
| Outbound port 25 | open, which many providers block permanently |
| TLS certificate | `mail.cicekgo.net` is already issued and renewing |
| Money | nothing |

The mail host stays `mail.cicekgo.net`. An MX may name any host; what matters
is that the name has a certificate and a matching reverse record, and it does.
A prettier `mail.dropgiftbox.com` would need a second certificate to buy
nothing.

## The four records (Cloudflare, DNS only — never proxied)

| Type | Name | Value | Note |
|---|---|---|---|
| MX | `dropgiftbox.com` | `mail.cicekgo.net` priority `10` | replaces `mx.turkticaret.net` |
| TXT | `dropgiftbox.com` | `v=spf1 mx -all` | replaces the turkticaret SPF |
| TXT | `mail._domainkey` | the DKIM value — 420 characters, printed by the command below | signs what we send |
| TXT | `_dmarc` | `v=DMARC1; p=none; rua=mailto:postmaster@dropgiftbox.com; adkim=r; aspf=r` | reports only, refuses nothing |

### Printing the DKIM value

The file on disk is a BIND fragment: the key is split across quoted chunks
because a TXT string cannot exceed 255 characters. Cloudflare wants it as one
value and joins nothing for you, so join it first:

```sh
ssh giftbox 'cat /opt/mail/dms/config/opendkim/keys/dropgiftbox.com/mail.txt'   | grep -o '"[^"]*"' | tr -d '"' | tr -d '
' | sed 's/^/
/'
```

Paste the whole line, `v=DKIM1;` to `IDAQAB`, with no line breaks. A DKIM
record broken across lines verifies as if the key were wrong, and the symptom
is mail landing in spam rather than an error anybody sees.

`p=none` is deliberate for the first weeks: it asks for reports without
refusing anything, so a misconfiguration shows up as a report rather than as
mail somebody never received. Tighten to `quarantine` once the reports are
clean.

**Changing the MX moves every address at this domain**, not just these two.
Anything currently delivered by turkticaret — registrar notices, an address
somebody was given once — stops arriving there and starts arriving here. Worth
five minutes in that panel before switching.

## Reading the mail

**Webmail: <https://webmail.cicekgo.net>** — the Roundcube already running on
this server. The address is the cicekgo one because that is the host it was
set up under; it serves every mailbox on the server, whatever the domain.
Log in with the full address, `support@dropgiftbox.com`, and its password.

Or any mail client:

| | |
|---|---|
| IMAP | `mail.cicekgo.net` port `993`, SSL/TLS |
| SMTP | `mail.cicekgo.net` port `465`, SSL/TLS |
| Username | the full address, not the part before the @ |

Simplest for one person: set a filter in Roundcube forwarding both addresses
to a personal one, and answer from there. Replies then come from the personal
address, so for anything a person will read — an App Review question, a KVKK
request — answer from the webmail itself, where the From: is the address the
documents promised.

## Two traps this hit on the way up

**`docker restart` is not enough.** docker-mailserver copies
`/tmp/docker-mailserver/opendkim` into `/etc/opendkim` when a container is
*created*. A restart keeps the container filesystem, so a key added afterwards
sits in the config directory, appears in every file you look at, and is
invisible to the running OpenDKIM. The symptom is `no signing table match for
'support@dropgiftbox.com'` in the mail log and `DKIM check: none` in a
verifier report — an unsigned message, with a published key and correct tables
sitting right there. The fix is to recreate, not restart:

```sh
ssh giftbox 'cd /opt/mail && docker compose up -d --force-recreate mailserver'
```

**Anything sending through this server must set `Date`.** Postfix adds it for
locally submitted mail but not for SMTP, and amavis rejects a message without
one: `554 5.6.0 Bounce — BAD HEADER, Missing required header field: "Date"`.
Python's `smtplib` does not add it. A script that sends from here needs both:

```python
msg["Date"] = formatdate(localtime=True)
msg["Message-ID"] = make_msgid(domain="dropgiftbox.com")
```

## Checking it works

```sh
# From anywhere, once DNS has propagated:
dig +short MX dropgiftbox.com          # -> mail.cicekgo.net
dig +short TXT mail._domainkey.dropgiftbox.com

# Then send a message to support@dropgiftbox.com and watch it land:
ssh giftbox 'docker exec mailserver tail -30 /var/log/mail/mail.log'
```

Send one to `check-auth@verifier.port25.com` from the new address and it
replies with SPF, DKIM and DMARC results in plain English.

That was done on 2026-09-01 and the reply reads:

```
SPF check:   pass
DKIM check:  pass (matches From: support@dropgiftbox.com)
```

DKIM matching the `From:` domain is the part that matters — that is the
alignment DMARC checks, and without it a passing signature proves nothing
about who sent the message. The reply arriving at all is the other half of the
test: it is an external sender delivering to `support@dropgiftbox.com`.

## What still points at the old provider

Nothing in the app or the website: both read the addresses from
`frontend/src/config.js`, and the app links the pages rather than the
mailboxes. Changing where the mail lands changes nothing that has to be
rebuilt.
