# Contributing

Maintainer notes for the SQL Server examples and their documentation. V4 is the
recommended API version; keep V3 examples available for compatibility.

For setup and use, read [README.en.md](README.en.md) or [README.md](README.md).

## Rule one: this repository cannot be run here

`sp_OACreate` builds a Windows COM object. The syntax-checking environment does
not provide Windows SQL Server, so it cannot execute the inline HTTP examples.

What **is** verified, and what every change must keep passing, is a parse with
Microsoft's own T-SQL parser:

```bash
docker run --rm -v "$PWD:/w:ro" tsql-check /w/examples/v4/*.sql /w/examples/v3/*.sql /w/outbox/*.sql
```

The image is built from `mcr.microsoft.com/dotnet/sdk:8.0` plus the NuGet
package `Microsoft.SqlServer.TransactSql.ScriptDom`, using `TSql160Parser`. That
proves the syntax is valid for SQL Server. It proves nothing about whether the
OLE calls succeed. Say so when reporting; do not describe this repository as
tested.

## Rule two: the key comes from a table, not the code

T-SQL has no environment variables, so the organisation-wide rule cannot be
followed literally. The equivalent is `dbo.PayamResanSettings`, read at the top
of every example:

```sql
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);
```

That table is the reader's own infrastructure, defined in the README, not a
helper from this repository. Never write a key into the body of an example, and
never commit a script carrying a real one.

## Rule three: the examples are the documentation

Each file carries `-- docs:start` and `-- docs:end`. The region between them is
lifted verbatim into the method's page on docs.payam-resan.com, so it is read by
people who have never seen this repository.

Two consequences:

- **Full-line comments are stripped** when the region is lifted. Anything the
  reader must see has to be code. The V4 `success` check is an `IF`, not a note.
- The file name matches the reference page slug exactly: `send-bulk.sql`,
  `status-by-user-trace-id.sql`. A path with two variants gets two files, the
  plain name for `POST` and a `-get` suffix for `GET`.

The API reference is available at [docs.payam-resan.com](https://docs.payam-resan.com).

Both READMEs list all operations in separate version tables: 26 V4 examples,
then 13 V3 examples. Update both tables, keep V4 first, and document the minimum
SQL Server version when adding or changing an example. The included outbox
sender uses V3; do not describe it as a V4 sender.

## Rule four: validate the response, and always destroy the object

V4 is the recommended version. Validate JSON and the envelope before reading
`success`, `errorCode`, `error`, `moreInfo` and `result`. V3 uses `Success`,
`ErrorCode`, `Error` and `Result`. Both versions document `200`, `429` and
`default` responses for every operation; HTTP errors may lack the normal
envelope. A missing success flag must never be treated as success.

For V4:

```sql
IF JSON_VALUE(@Response, N'$.success') <> N'true'
```

And `sp_OADestroy` runs in every example, before the check. A COM object left
behind stays inside the SQL Server process until the service restarts. Put the
destroy **before** the `THROW`, never after it.

Read the body with `sp_OAMethod`, not `sp_OAGetProperty`: the latter truncates
long strings, and `GetToken` and `GetInbox` can return long ones.

Every HTTP request, including GET variants and the V3 outbox sender, includes
the `source-app: fsc-tsql` header.

## Rule five: JSON arrays need JSON_QUERY

`FOR JSON` nested in a subquery embeds correctly, but a string built by hand
does not: without `JSON_QUERY` it lands in the body as escaped text and the
service silently fails to see an array. Scalar arrays have no direct `FOR JSON`
form. Status examples build them with `STRING_AGG` inside `JSON_QUERY`:
V4 `ids` and `userTraceIds` contain strings, while V3 `Ids` and `UserTraceIds`
contain numbers. Use `STRING_ESCAPE` for string elements, including template
`parameters` arrays. Preserve V4 message, tracking, group and campaign ids as
strings throughout.

## Rule six: state the version floor per file

The baseline is SQL Server 2016 for `JSON_VALUE` and `OPENJSON`. Files with a
higher floor say so in their headers: both versions' status files need 2017 for
`STRING_AGG`; V3 `send.sql` and both versions'
`send-token-single-concat-param-get.sql` need 2019 for a UTF-8 collation.
V4 `send.sql` uses POST JSON and stays at 2016. Percent-encoding requires UTF-8
bytes, and T-SQL has no built-in encoder. Database compatibility level must be
at least 130 for `OPENJSON`.

If a change raises a floor, write it in the file header **and** in the README
table. A floor that is only in one of the two is how this gets wrong.

## Rule seven: a version is a folder

A new service version means a new `examples/v<n>/`. No file inside an existing
version folder is moved or renamed; older versions still have users.

## Secrets

No key, no real phone number and no customer name goes into a file here, not
even a dead one. Example numbers are `9121112222` upward and the example key is
`123456-XXXXXXXXXXXXXXX`.

## Layout

| Path | What it holds |
|---|---|
| `examples/v4/` | 26 self-contained scripts for the recommended API version, using `sp_OACreate` |
| `examples/v3/` | 13 self-contained scripts retained for compatibility |
| `outbox/` | schema, queueing procedure and V3 PowerShell sender |

## Before every commit

```bash
docker run --rm -v "$PWD:/w:ro" tsql-check /w/examples/v4/*.sql /w/examples/v3/*.sql /w/outbox/*.sql
```

The PowerShell sender in `outbox/` is checked the way the powershell repository
checks its own files: it must start with a UTF-8 BOM and parse without errors.

## Git

Semantic messages, `type(scope): subject`, with no explanatory body and no
attribution trailer. Commits here are authored as Payam Resan.
