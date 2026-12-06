# Working with this repository

You are looking at T-SQL examples for the **Payam Resan** SMS web service
(`www.payam-resan.com`), an Iranian SMS provider. V4 is recommended for new
integrations; V3 remains available for compatibility. Someone is probably
asking you to send SMS from inside SQL Server — usually from an ERP, accounting
or clinic system where the business logic already lives in the database.

Before you write anything, read the next two sections. This repository has a
recommended route and a discouraged one, and the discouraged one is the one that
looks easier.

## Read this first: these examples are parsed, not run

Every other language repository in this organisation is verified by executing
the examples. This one is not, and the reason is structural: `sp_OACreate`
builds a COM object, COM is Windows-only, and there is no SQL Server on the
machine where these are checked.

What is verified is a parse with Microsoft's own `ScriptDom`. That proves the
syntax is valid for SQL Server. It proves nothing about whether the OLE calls
succeed. Do not describe this repository as tested, and treat the first run on
the user's instance as the real test.

## Rule 1: prefer the outbox, not the inline call

An outbox is the recommended production pattern. The included `outbox/` sender
uses V3; the V4 examples live in `examples/v4/`. Inline examples are for cases
that require a call from a procedure. Never make an HTTP call from a trigger.

The business logic calls `dbo.QueueSms`, which only inserts a row and returns
its key; a SQL Agent job runs `03-send-outbox.ps1` every minute, batches the
pending rows and posts `SendMultiple`.

The load-bearing design decision is worth stating plainly: **the outbox table's
key is the `UserTraceId` sent to the service.** After a timeout you can ask
`StatusByUserTraceId` whether the message was registered, without storing the
service's own id anywhere.

What you gain: the business transaction never waits on the network, retries and
attempt counts fall out naturally, and nothing has to be enabled on the database
engine, because the sender lives outside SQL Server.

What it costs: sending is up to a minute late rather than instant, SQL Server
Express has no SQL Agent at all, and the sending half is PowerShell rather than
T-SQL.

**Never send directly from a trigger.** A trigger should call `dbo.QueueSms`.

## Rule 2: what the inline route costs

`Ole Automation Procedures` has to be enabled, and there are three consequences
the user must accept before you write this code:

1. It is enabled on the **whole SQL Server instance**. That is a sysadmin action
   and it does not stop at this database.
2. The COM object is created **inside the SQL Server process**. Skip
   `sp_OADestroy` and you leak memory until the service restarts.
3. **The call blocks.** If the service is slow to answer, the transaction that
   called this code stays open just as long.

```sql
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'Ole Automation Procedures', 1;
RECONFIGURE;
```

Start with `examples/v4/get-account-info.sql`: it checks the key and connection
without sending a message. The compatibility equivalent is
`examples/v3/account-info.sql`.

## Rule 3: the version floor is per file, not per repository

The baseline for both versions is SQL Server 2016, with database compatibility
level 130 or above for `OPENJSON`. The exceptions are:

| API version | Files | Needs | Why |
|---|---|---|---|
| V4 | `status-by-id.sql`, `status-by-user-trace-id.sql` | 2017 | `STRING_AGG` builds arrays of string ids |
| V4 | `send-token-single-concat-param-get.sql` | 2019 | UTF-8 bytes for percent-encoding |
| V3 | `status-by-id.sql`, `status-by-user-trace-id.sql` | 2017 | `STRING_AGG` builds arrays of numeric ids |
| V3 | `send.sql`, `send-token-single-concat-param-get.sql` | 2019 | UTF-8 bytes for percent-encoding |

V4 `send.sql` uses POST JSON and stays at 2016. V3 `send.sql` is a longer GET
example; prefer V3 `SendBulk` unless GET is specifically needed.

Both versions' `send-token-single-get.sql` examples stay at 2016 because their
values are ASCII. For Persian values, prefer POST or use the UTF-8 encoding
pattern from the same version's concatenated-parameter GET example. V4's GET
parameter is `P`, while V3 uses `p`.

## Rule 4: the key lives in a table, not the code

T-SQL has no environment variables, so the "read the key from the environment"
rule every other repository follows has no meaning here. The database equivalent
is a settings table with restricted access:

```sql
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);
```

Three things follow: never write the key into the body of a procedure, take the
`DENY SELECT` on that table seriously, and never commit a script that carries
the real key.

## Rule 5: read the response with `sp_OAMethod`, not `sp_OAGetProperty`

`sp_OAGetProperty` can truncate long strings. The response from `GetToken` or
`GetInbox` can be long, so keep `sp_OAMethod` for the body. Destroy the object
before validating the response and throwing an error:

```sql
EXEC sp_OAMethod @Object, N'responseText', @Response OUTPUT;
EXEC sp_OADestroy @Object;

IF ISNULL(ISJSON(@Response), 0) <> 1
    THROW 50000, N'پاسخ وب‌سرویس JSON معتبر نیست.', 1;

IF NOT EXISTS (SELECT 1 FROM OPENJSON(@Response) WHERE [key] = N'success' AND [type] = 3)
   OR (SELECT COUNT(*) FROM OPENJSON(@Response) WHERE [key] IN (N'errorCode', N'error', N'moreInfo', N'result')) <> 4
    THROW 50000, N'ساختار پاسخ وب‌سرویس معتبر نیست.', 1;

IF JSON_VALUE(@Response, N'$.success') <> N'true'
BEGIN
    DECLARE @Error nvarchar(2048) = CONCAT(
        N'ناموفق. کد ', JSON_VALUE(@Response, N'$.errorCode'),
        N': ', JSON_VALUE(@Response, N'$.error'),
        N' ', JSON_VALUE(@Response, N'$.moreInfo'));
    THROW 50000, @Error, 1;
END;
```

The V4 examples also check whether `result` has the operation's expected array
or object type. V3 uses `Success`, `ErrorCode`, `Error` and `Result`; retain its
field casing. A missing success flag must fail validation. `JSON_VALUE` returns
text, so compare a validated boolean field with the string `N'true'`.

A `THROW` skips everything below it. A destroy placed after validation leaks on
the error path, inside the SQL Server process.

## Rule 6: arrays need `JSON_QUERY`

Without it the inner JSON string is embedded as escaped text, the service does
not see an array, and there is no clear error to tell you so. Use `STRING_ESCAPE`
for each string element when constructing scalar arrays. Template `parameters`
is an array of strings, not an object with numbered properties.

## Rule 7: validate the envelope, not just HTTP status

Both versions document `200`, `429` and `default` responses for every operation.
HTTP `200` alone does not establish success. HTTP errors may lack the normal
JSON envelope, so validate the body before reading its fields. In V4 inspect
`success`; the V3 equivalent is `Success`.

Check COM creation separately. A nonzero creation status can indicate an OLE
Automation or COM configuration problem before an HTTP request is made.
Every request, including GET variants and the V3 outbox sender, includes the
`source-app: fsc-tsql` header.

## Rule 8: pick the right V4 method

V4 uses `https://www.payam-resan.com/uapi/v4`. `Send` and `SendBulk` both use
POST and the same request and response schemas. `SendMultiple` accepts a
separate text and sender per recipient.

For a code without a dedicated template, use `SendOtp` or `SendVoiceOtp`.
Voice OTP also supports landlines. Codes contain 4–8 digits. Approved templates
use `SendTokenSingle`, `SendTokenSingleConcatParam` or `SendTokenMulti`.
`GetToken` lists templates; it does not generate a login token. Template status
`2` is approved, `1` pending, `3` rejected and `4` permanently rejected.

V4 POST fields use `apiKey`, `templateKey`, `destination`, `p1`–`p10` or `p`.
Its two GET variants use `ApiKey`, `TemplateKey`, `Destination`, `P1`–`P10` or
`P`. Prefer POST to keep keys and template values out of URLs.

Phonebook contacts are matched by `mobile`; inspect row-level `errors` even
when `success` is true. Campaign drafts estimate costs without sending;
finalization sends, and failed finalization retains the draft. A failed
`campaign/submit` deletes its new draft. Use Tehran local timestamps without
`Z` or an offset. Wait for `recipientsSeeded: true` before fetching recipients;
paginate from `page: 1` through `totalPages`. Campaign recipient statuses have
their own code table, separate from message delivery statuses.

The complete, separate V4 and V3 operation tables are in [README.md](README.md)
and [README.en.md](README.en.md), with V4 first. Keep both tables complete when
adding an example.

For V3 compatibility, use `https://www.payam-resan.com/api/V3`. Its `Send` is
GET; prefer `SendBulk` for free text. OTP uses an approved template, and
`TokenList` lists the account's templates (statuses `1`, `2`, `3`).

## Rule 9: phone numbers and tracking ids

Use `9121112222` or `989121112222` without a leading zero. Voice OTP also
accepts landlines. V4 message, tracking, group and campaign ids are strings;
keep them as text in SQL, including the `ids` and `userTraceIds` status arrays.
V3 message and tracking ids are numeric.

Supply a unique tracking id wherever the method accepts it. After a timeout or
uncertain outcome, check `StatusByUserTraceId` before resending. Status code
`8` means the id is absent from the account. Both single-template methods lack
a tracking-id input; use `SendTokenMulti` with one recipient when needed.
V3 GET `Send` also lacks a tracking-id input.

The 99-recipient cap applies to V3 `SendBulk`, `SendMultiple` and
`SendTokenMulti`; the included V3 outbox batches at that size. Do not copy this
V3 limit into V4 guidance without a V4 specification requirement.

## Rule 10: distinguish API errors from HTTP throttling

In V4, API error `20` (`OtpApiLimitReached`) means the account's separate
daily/nightly OTP quota is exhausted. It is not HTTP `429` request throttling.
Read `moreInfo` for additional quota details. Correct invalid credentials,
permissions, destinations or an empty balance before retrying; check tracking
status after an unclear send outcome.

For V3, these errors are not worth retrying until the cause is fixed:

`1`, `2`, `3`, `6`, `8`, `9`, `10`, `11`, `12`, `13`, `14`, `19`

V3 error `19` is an empty balance, and `10` means the outbound IP is not on the
allowlist. Treat an unknown V3 code like `100`: check `StatusByUserTraceId`
before resending. V3 error `20` is a rate limit; do not apply that meaning to
V4. The included outbox caps attempts at five.

## Rule 11: delivery status is a poll, not a callback

In both versions, codes `0`, `1`, `2`, `3` and `10` are still in flight: query
again after a few minutes. Codes `4`–`7`, `9` and `11`–`16` are final delivery
outcomes; `17`–`21` mean not sent, and `8` means the id is absent. Do not resend
an in-flight message. Report an unknown code instead of assuming delivery.
Use V4 `statusCode` or V3 `StatusCode`, never the human-readable status text.

## Rule 12: persist incoming messages promptly

V4 `GetInbox` returns unread messages and marks returned messages read. Its
sender field is `from`; its `time` is Tehran local time with the format
`yyyy-MM-dd HH:mm:ss`.

V3 `GetInbox` retrieves the entire current inbox and permanently removes
returned messages. A later call cannot retrieve them again. Its sender field
is `Form`, not `From`.

Persist either version's results promptly in a background job. Rolling back a
local database transaction cannot undo the remote inbox operation.

## Checking without spending credit

For V4, copy an example and replace the production URL prefix with
`https://www.payam-resan.com/uapi/v4/sandbox`, retaining the operation path.
`SendMultiple` is unavailable there. HTTP `404` or `405` is not a successful
check; neither is another unsuccessful HTTP response or an invalid envelope.
Sandbox checks do not establish production credentials, permissions or delivery.

For V3, replace `V3` with `V3SandBox`. `TokenList` is unavailable there.
The V3 simulator returns credit `1234567`, invented sender lines and accepts
any key. Its success proves nothing about the real key.

Neither sandbox sends a real message or spends credit. SQL syntax parsing is
separate from either sandbox and does not execute COM or service calls.

## A note on the PowerShell sender

`outbox/03-send-outbox.ps1` must be saved with a UTF-8 BOM. Without it, Windows
PowerShell 5.1 reads it as ANSI and the Persian text breaks. It uses
`System.Data.SqlClient` from .NET and needs no PowerShell module.

## Where the authoritative answers are

- Method reference and error tables: <https://docs.payam-resan.com>
- Machine-readable OpenAPI: <https://github.com/Mojeshahr/sms-webservice-spec>

If the spec and these examples ever disagree, the spec wins — report it as a bug
rather than guessing.
