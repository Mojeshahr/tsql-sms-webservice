<div align="center">

<a href="https://payam-resan.com">
  <img src=".github/assets/logo.svg" width="64" height="64" alt="Payam Resan">
</a>

<h1>T-SQL examples for the Payam Resan SMS web service</h1>

Send SMS from inside SQL Server, through the <a href="https://payam-resan.com"><b>Payam Resan SMS panel</b></a><br>
V4 examples for new integrations, V3 compatibility examples, and an outbox pattern

[![API](https://img.shields.io/badge/API-V3%20%26%20V4-0a7cbd)](https://payam-resan.com)
[![SQL Server](https://img.shields.io/badge/SQL%20Server-2016%2B-cc2927)](https://learn.microsoft.com/sql)
[![Dependencies](https://img.shields.io/badge/dependencies-none-2ea44f)](#quick-start--v4)
[![License](https://img.shields.io/badge/license-MIT-6e7781)](LICENSE)

<a href="README.md">فارسی</a> · <b>English</b>

</div>

<sub>Looking for another language? The same examples exist for the others at
[github.com/Mojeshahr](https://github.com/Mojeshahr).</sub>

---

## Who this is for

For accounting, inventory, clinic and ERP systems whose business logic runs in
SQL Server stored procedures. **V4 is recommended for new integrations.**
The V3 examples remain available for compatibility.

## Before you start

The inline examples use `sp_OACreate` to create a Windows COM object. They
require Windows SQL Server and `Ole Automation Procedures`, enabled by a
sysadmin for the whole instance. The object runs inside SQL Server and every
HTTP call blocks its caller until the response arrives. Always retain
`sp_OADestroy` before response validation or `THROW`.

Use an outbox for production business transactions. **Never send directly from
a trigger:** queue the message instead. The included [V3 outbox](#the-v3-outbox-pattern)
is documented below for existing integrations.

## Quick start — V4

For the inline examples, enable OLE Automation once per SQL Server instance:

```sql
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'Ole Automation Procedures', 1;
RECONFIGURE;
```

Create the settings table once per database, keeping the key out of procedures:

```sql
CREATE TABLE dbo.PayamResanSettings (
    ApiKey nvarchar(100) NOT NULL,
    Sender bigint        NULL
);

INSERT INTO dbo.PayamResanSettings (ApiKey, Sender)
VALUES (N'123456-XXXXXXXXXXXXXXX', 30004040);

DENY SELECT ON dbo.PayamResanSettings TO public;
```

Replace the sample key and sender privately. Arrange restricted access for the
execution account; the `DENY SELECT` intentionally prevents ordinary users from
reading the settings. Start with [get-account-info.sql](examples/v4/get-account-info.sql),
which sends nothing and spends no credit:

```bash
sqlcmd -S . -d YourDatabase -i examples/v4/get-account-info.sql
```

Before running a sending example, replace its sample recipients, template key,
and text. Production URLs send real messages and spend credit. For phonebook
and campaign operations, replace `@GroupId` or `@CampaignId` with the string id
returned by the preceding operation.

After updating the sample recipients and text, send a common message with
[send-bulk.sql](examples/v4/send-bulk.sql):

```bash
sqlcmd -S . -d YourDatabase -i examples/v4/send-bulk.sql
```

**Requires** SQL Server 2016 or later, database compatibility level 130 or above,
and Windows COM support. Some scripts require a newer SQL Server version as
listed below. The examples add no library or module dependency.

---

## Which V4 method do I want

| If you want to… | Use |
|---|---|
| send one text to several people with tracking ids | `Send` or `SendBulk` |
| send a different text or use a different line per recipient | `SendMultiple` |
| send an SMS or voice code without a dedicated template | `SendOtp` or `SendVoiceOtp` |
| send one approved template with individual parameters | `SendTokenSingle` |
| pass template values separated by semicolons | `SendTokenSingleConcatParam` |
| send a template to several recipients with tracking ids | `SendTokenMulti` |
| manage groups and contacts | `phonebook/*` |
| estimate and send a campaign | `campaign/draft`, then `campaign/draft/finalize` |

## The V4 methods — recommended

| Example | Service method | What it does |
|---|---|---|
| [get-account-info.sql](examples/v4/get-account-info.sql) | `POST /GetAccountInfo` | Balance and sender lines permitted for the key |
| [send.sql](examples/v4/send.sql) | `POST /Send` | One text to recipients, with individual tracking ids |
| [send-bulk.sql](examples/v4/send-bulk.sql) | `POST /SendBulk` | The same request and response schemas as Send |
| [send-multiple.sql](examples/v4/send-multiple.sql) | `POST /SendMultiple` | A separate text and sender per recipient |
| [send-otp.sql](examples/v4/send-otp.sql) | `POST /SendOtp` | A 4–8 digit SMS code without a dedicated template |
| [send-voice-otp.sql](examples/v4/send-voice-otp.sql) | `POST /SendVoiceOtp` | A 4–8 digit code by voice; also accepts landlines |
| [send-token-multi.sql](examples/v4/send-token-multi.sql) | `POST /SendTokenMulti` | One approved template to several recipients |
| [send-token-single.sql](examples/v4/send-token-single.sql) | `POST /SendTokenSingle` | A template with individual parameters |
| [send-token-single-get.sql](examples/v4/send-token-single-get.sql) | `GET /SendTokenSingle` | The same, with query parameters |
| [send-token-single-concat-param.sql](examples/v4/send-token-single-concat-param.sql) | `POST /SendTokenSingleConcatParam` | A template with semicolon-separated parameters |
| [send-token-single-concat-param-get.sql](examples/v4/send-token-single-concat-param-get.sql) | `GET /SendTokenSingleConcatParam` | The same, with UTF-8 encoded query parameters |
| [get-token.sql](examples/v4/get-token.sql) | `POST /GetToken` | Templates and approval statuses |
| [status-by-id.sql](examples/v4/status-by-id.sql) | `POST /StatusById` | Delivery status by message ids |
| [status-by-user-trace-id.sql](examples/v4/status-by-user-trace-id.sql) | `POST /StatusByUserTraceId` | Delivery status by your tracking ids |
| [get-inbox.sql](examples/v4/get-inbox.sql) | `POST /GetInbox` | Unread messages; returned messages are marked read |
| [phonebook-groups.sql](examples/v4/phonebook-groups.sql) | `POST /phonebook/groups` | List phonebook groups |
| [phonebook-group.sql](examples/v4/phonebook-group.sql) | `POST /phonebook/group` | Create a group |
| [phonebook-group-with-contacts.sql](examples/v4/phonebook-group-with-contacts.sql) | `POST /phonebook/group-with-contacts` | Create a group with contacts |
| [phonebook-contacts.sql](examples/v4/phonebook-contacts.sql) | `POST /phonebook/contacts` | Add or update group contacts |
| [phonebook-contacts-remove.sql](examples/v4/phonebook-contacts-remove.sql) | `POST /phonebook/contacts/remove` | Remove group contacts |
| [campaign-draft.sql](examples/v4/campaign-draft.sql) | `POST /campaign/draft` | Create a draft and cost estimate without sending |
| [campaign-draft-finalize.sql](examples/v4/campaign-draft-finalize.sql) | `POST /campaign/draft/finalize` | Finalize a draft for sending |
| [campaign-submit.sql](examples/v4/campaign-submit.sql) | `POST /campaign/submit` | Create and finalize a campaign in one request |
| [campaign-get.sql](examples/v4/campaign-get.sql) | `POST /campaign/get` | Campaign progress and costs |
| [campaign-search.sql](examples/v4/campaign-search.sql) | `POST /campaign/search` | Search campaigns, one page at a time |
| [campaign-recipients.sql](examples/v4/campaign-recipients.sql) | `POST /campaign/recipients` | Campaign recipients and statuses, one page at a time |

In V4, `Send` and `SendBulk` both use POST and share the same request and
response schemas. Both support several recipients and per-recipient tracking
ids; the specification defines no behavioral difference beyond their paths.

### V4 requests and responses

The production base URL is `https://www.payam-resan.com/uapi/v4`.
POST JSON uses `apiKey`, `templateKey`, `destination`, `p1`–`p10` or `p`.
The two GET variants use `ApiKey`, `TemplateKey`, `Destination`, `P1`–`P10` or
`P`. Prefer POST to keep the key and template values out of URLs and logs.
All examples send the `source-app: fsc-tsql` header.

Validate JSON and its envelope before reading `success`, `errorCode`, `error`,
`moreInfo` and `result`. HTTP `200` alone does not mean success; HTTP `429` and
other HTTP errors can lack the usual envelope. API error `20`
(`OtpApiLimitReached`) means the account's daily/nightly OTP quota is exhausted;
it is different from HTTP `429` request throttling.

Message, tracking, group and campaign ids are **strings**, including the `ids`
and `userTraceIds` status arrays. Preserve them as text. Supply `userTraceId`
where supported; after a timeout or uncertain outcome, check
`StatusByUserTraceId` before resending. The two single-template methods do not
accept a tracking id; use `SendTokenMulti` with one recipient when needed.
`GetToken` lists templates, not login tokens. Template `status` values are
`1` pending, `2` approved, `3` rejected and `4` permanently rejected.

Choose an approved template key from `GetToken`. `SendTokenSingleConcatParam`
passes values in one `p` string separated by `;`, in placeholder-number order;
its GET variant calls that parameter `P`. `SendTokenMulti` takes an array of
strings in the same order, while `SendTokenSingle` uses `p1` through `p10`.

Recipient numbers contain digits without a leading zero, such as `9121112222`
or `989121112222`. `SendVoiceOtp` also supports landlines. Delivery statuses
`0`, `1`, `2`, `3` and `10` are still in flight: poll again after a few minutes.
Status `8` means the id is absent from the account. Branch on `statusCode`,
not the status text. Save inbox messages promptly: `GetInbox` marks returned
messages read. Its sender field is `from`.

### V4 phonebook and campaigns

Contacts are matched by `mobile`. Adding an existing number updates its details;
changing a number requires adding the new one and, after success, removing the
old one. Inspect per-row `errors` even when `success` is true. Group listings
return metadata and counts; the specification has no contact-list endpoint.

Times use Tehran local time (`UTC+03:30`) without `Z` or an offset. Use
`YYYY-MM-DDTHH:mm:ss`, with optional fractional seconds, for `date-time-local`
fields. Inbox `time` uses `yyyy-MM-dd HH:mm:ss`. `sendTime: null` means immediate
sending. A draft only estimates costs; finalization triggers sending. Failed
finalization retains the draft; failed `campaign/submit` deletes its new draft.

Campaign search and recipients use `page: 1` through `totalPages`, returning
`items` and `totalCount`; the server sets page size. Wait for
`recipientsSeeded: true` before fetching recipients. Campaign recipient statuses
have their own code table, separate from delivery statuses. All amounts are in
rials; `reducedCredit` is deducted credit minus refunded credit. `createdAt`
is creation time, not the requested send time. An empty `scheduledAt` does not
establish immediate sending: also inspect campaign status. Completed processing
does not mean every message was delivered. Search lists API-created campaigns,
not necessarily campaigns created in the account panel.

### V4 sandbox

Copy an example and replace its production URL prefix with
`https://www.payam-resan.com/uapi/v4/sandbox`. Retain the operation path.
The sandbox sends no real messages and spends no credit. `SendMultiple` is
unavailable there; HTTP `404` or `405` is not a successful check. Other
unsuccessful HTTP responses or missing/invalid envelopes are failures.
Sandbox checks do not verify production credentials, permissions or delivery.

---

## The V3 methods — compatibility reference

For existing integrations, the base URL remains
`https://www.payam-resan.com/api/V3`. Start with
[account-info.sql](examples/v3/account-info.sql) to inspect balance and lines.

| Example | Service method | What it does |
|---|---|---|
| [account-info.sql](examples/v3/account-info.sql) | `POST /AccountInfo` | Balance and active sender lines |
| [send.sql](examples/v3/send.sql) | `GET /Send` | One text to one or more numbers |
| [send-bulk.sql](examples/v3/send-bulk.sql) | `POST /SendBulk` | One text to many recipients, with tracking ids |
| [send-multiple.sql](examples/v3/send-multiple.sql) | `POST /SendMultiple` | A separate text per recipient |
| [send-token-single.sql](examples/v3/send-token-single.sql) | `POST /SendTokenSingle` | Send a template to one number |
| [send-token-single-get.sql](examples/v3/send-token-single-get.sql) | `GET /SendTokenSingle` | The same, over GET |
| [send-token-single-concat-param.sql](examples/v3/send-token-single-concat-param.sql) | `POST /SendTokenSingleConcatParam` | Template values separated by ; in p |
| [send-token-single-concat-param-get.sql](examples/v3/send-token-single-concat-param-get.sql) | `GET /SendTokenSingleConcatParam` | The same, over GET with UTF-8 encoding |
| [send-token-multi.sql](examples/v3/send-token-multi.sql) | `POST /SendTokenMulti` | One template, many recipients |
| [token-list.sql](examples/v3/token-list.sql) | `POST /TokenList` | Templates and approval statuses |
| [status-by-id.sql](examples/v3/status-by-id.sql) | `POST /StatusById` | Delivery status by the service's ids |
| [status-by-user-trace-id.sql](examples/v3/status-by-user-trace-id.sql) | `POST /StatusByUserTraceId` | Delivery status by your tracking ids |
| [get-inbox.sql](examples/v3/get-inbox.sql) | `POST /GetInbox` | Retrieve and consume the current inbox |

V3 uses `ApiKey`, `Success`, `ErrorCode`, `Error` and `Result`, with numeric
message and tracking ids. Every operation documents `200`, `429` and `default`
responses; HTTP errors may lack the normal envelope. Validate JSON and
`Success` before reading results. `SendBulk`, `SendMultiple` and `SendTokenMulti`
accept at most 99 recipients per request. Prefer POST `SendBulk` over GET
`Send` for free text. `Send` and both single-template methods have no tracking-id
input. Template approval status `2` is sendable.

V3 requests also include the `source-app: fsc-tsql` header. Keep the two
versions' field casing and id types separate when adapting an integration.

The V3 inbox sender field is `Form`. `GetInbox` retrieves the entire current
inbox and permanently removes returned messages; a later call cannot retrieve
them again. Persist them promptly; rolling back local storage cannot restore
messages consumed by the service.

For checks without sending, copy an example and replace `V3` with `V3SandBox`
in the URL. `TokenList` is unavailable there. The V3 simulator accepts any key,
returns credit `1234567` and invented sender lines; success does not validate
your production key.

## The V3 outbox pattern

The included sender targets V3. Your business logic calls `dbo.QueueSms` to
insert a row; a SQL Agent job runs the PowerShell sender outside the business
transaction. The table key is the V3 `UserTraceId` sent to the service, allowing
status lookup after an uncertain result.

| File | What it does |
|---|---|
| [01-schema.sql](outbox/01-schema.sql) | Settings and outbox tables |
| [02-queue-sms.sql](outbox/02-queue-sms.sql) | Queueing procedure; makes no HTTP call |
| [03-send-outbox.ps1](outbox/03-send-outbox.ps1) | V3 `SendMultiple` sender, run from an Agent job every minute |

Sending may be delayed by up to a minute. SQL Server Express has no SQL Agent;
use an external scheduler. The sender uses `System.Data.SqlClient` without a
PowerShell module and must retain its UTF-8 BOM for Windows PowerShell 5.1.
After an uncertain send, check `StatusByUserTraceId` before retrying.

---

## SQL Server version requirements

The baseline for both versions is SQL Server 2016 with compatibility level 130.
These scripts have higher requirements:

| API version | Files | Minimum SQL Server | Why |
|---|---|---|---|
| V4 | [status-by-id.sql](examples/v4/status-by-id.sql), [status-by-user-trace-id.sql](examples/v4/status-by-user-trace-id.sql) | 2017 | `STRING_AGG` builds arrays of string ids |
| V4 | [send-token-single-concat-param-get.sql](examples/v4/send-token-single-concat-param-get.sql) | 2019 | UTF-8 bytes for percent-encoding |
| V3 | [status-by-id.sql](examples/v3/status-by-id.sql), [status-by-user-trace-id.sql](examples/v3/status-by-user-trace-id.sql) | 2017 | `STRING_AGG` builds arrays of numeric ids |
| V3 | [send.sql](examples/v3/send.sql), [send-token-single-concat-param-get.sql](examples/v3/send-token-single-concat-param-get.sql) | 2019 | UTF-8 bytes for percent-encoding |

The single-template GET examples with individual parameters contain only ASCII
values and need SQL Server 2016. For Persian values, use POST or the UTF-8
encoding pattern in the concatenated-parameter GET example.

## Using the examples in your own project

Copy the selected script; each is self-contained and reads its key from
`dbo.PayamResanSettings`. Keep `FOR JSON` for objects, `JSON_QUERY` for embedded
arrays, and `STRING_ESCAPE` when constructing arrays of strings. Keep the
response read via `sp_OAMethod @Object, N'responseText', @Response OUTPUT`;
`sp_OAGetProperty` can truncate long response text.

These examples are checked for syntax with Microsoft's ScriptDom parser.
They are not executed against SQL Server in this check; COM calls, networking
and service behavior require verification on the target Windows instance.

## Key security

The API key is a secret. Keep it in the restricted settings table, grant only
the execution account the required access, and never commit real keys or put
them in procedure bodies. Prefer POST to keep secrets out of URL logs. If a key
is exposed, revoke it in the account panel and create a replacement.

## Layout

| Path | What it holds |
|---|---|
| [examples/v4/](examples/v4/) | 26 self-contained V4 operation examples; recommended version |
| [examples/v3/](examples/v3/) | 13 V3 operation examples for compatibility |
| [outbox/](outbox/) | Queue schema, procedure and V3 PowerShell sender |

Versioned folders keep each API's request and response formats separate.

## Documentation and support

The full guide to the web service is at
[docs.payam-resan.com](https://docs.payam-resan.com), and the machine-readable
OpenAPI description is in
[sms-webservice-spec](https://github.com/Mojeshahr/sms-webservice-spec).

Question or bug? [Open an issue](https://github.com/Mojeshahr/tsql-sms-webservice/issues)
or contact [support](https://payam-resan.com).

## License

Released under the MIT license. Full text in [`LICENSE`](LICENSE).

<br>
<div align="center">
  <sub>
    <img src=".github/assets/logo.svg" width="16" height="16" alt="" align="top">
    &nbsp;<b>Payam Resan SMS Panel - Moje Shahr</b>&nbsp;
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset=".github/assets/mojeshahr-dark.svg">
      <img src=".github/assets/mojeshahr-light.svg" width="16" height="16" alt="" align="top">
    </picture>
  </sub>
  <br>
  <sub>
    <a href="https://payam-resan.com">payam-resan.com</a>
    &nbsp;·&nbsp;
    <a href="https://mojeshahr.ir">mojeshahr.ir</a>
  </sub>
</div>
