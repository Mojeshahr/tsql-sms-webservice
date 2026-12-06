<div align="center">

<a href="https://payam-resan.com">
  <img src=".github/assets/logo.svg" width="64" height="64" alt="پیام رسان">
</a>

<h1>نمونه‌کدهای T-SQL وب‌سرویس پیام رسان</h1>

ارسال پیامک از داخل SQL Server، برای <a href="https://payam-resan.com"><b>پنل پیامکی پیام رسان</b></a><br>
نمونه‌های نسخه ۴ برای اتصال جدید، نسخه ۳ برای سازگاری و الگوی صندوق خروجی

[![API](https://img.shields.io/badge/API-V3%20%26%20V4-0a7cbd)](https://payam-resan.com)
[![SQL Server](https://img.shields.io/badge/SQL%20Server-2016%2B-cc2927)](https://learn.microsoft.com/sql)
[![Dependencies](https://img.shields.io/badge/dependencies-none-2ea44f)](#شروع-سریع--نسخه-۴)
[![License](https://img.shields.io/badge/license-MIT-6e7781)](LICENSE)

<b>فارسی</b> · <a href="README.en.md">English</a>

</div>

<sub>دنبال زبان دیگری هستید؟ همین نمونه‌ها برای زبان‌های دیگر هم در
[github.com/Mojeshahr](https://github.com/Mojeshahr) هست.</sub>

---

## این مخزن برای کیست

برای نرم‌افزارهای حسابداری، انبار، مطب و ERP که منطق کسب‌وکارشان در استورد
پروسیجرهای SQL Server اجرا می‌شود. **نسخه ۴ برای اتصال‌های جدید پیشنهاد می‌شود.**
نمونه‌های نسخه ۳ برای سازگاری با اتصال‌های موجود نگه داشته شده‌اند.

## پیش از شروع

نمونه‌های درجا با `sp_OACreate` یک شیء COM ویندوزی می‌سازند؛ بنابراین به
SQL Server ویندوزی و فعال بودن `Ole Automation Procedures` نیاز دارند.
فعال‌سازی کار sysadmin است و کل نمونه SQL Server را تحت تأثیر قرار می‌دهد.
شیء داخل پردازش SQL Server ساخته می‌شود و تماس HTTP تا دریافت پاسخ، فراخواننده
را معطل نگه می‌دارد. `sp_OADestroy` را پیش از اعتبارسنجی پاسخ و `THROW` نگه دارید.

برای تراکنش‌های عملیاتی از صندوق خروجی استفاده کنید. **از تریگر مستقیم نفرستید؛**
پیام را در صف بگذارید. [صندوق خروجی نسخه ۳](#الگوی-صندوق-خروجی-نسخه-۳) موجود در
این مخزن برای اتصال‌های قبلی در ادامه معرفی شده است.

## شروع سریع — نسخه ۴

برای نمونه‌های درجا، یک بار روی نمونه SQL Server فعال کنید:

```sql
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'Ole Automation Procedures', 1;
RECONFIGURE;
```

جدول تنظیمات را یک بار در دیتابیس بسازید تا کلید داخل پروسیجر نباشد:

```sql
CREATE TABLE dbo.PayamResanSettings (
    ApiKey nvarchar(100) NOT NULL,
    Sender bigint        NULL
);

INSERT INTO dbo.PayamResanSettings (ApiKey, Sender)
VALUES (N'123456-XXXXXXXXXXXXXXX', 30004040);

DENY SELECT ON dbo.PayamResanSettings TO public;
```

کلید و خط نمونه را به‌صورت خصوصی جایگزین کنید. دسترسی محدود حساب اجرایی را
تنظیم کنید؛ `DENY SELECT` عمداً جلوی خواندن تنظیمات توسط کاربران عادی را می‌گیرد.
با [get-account-info.sql](examples/v4/get-account-info.sql) شروع کنید؛ چیزی
نمی‌فرستد و اعتباری کم نمی‌کند:

```bash
sqlcmd -S . -d YourDatabase -i examples/v4/get-account-info.sql
```

پیش از اجرای نمونه ارسال، شماره‌ها، کلید قالب و متن نمونه را عوض کنید.
نشانی‌های عملیاتی پیام واقعی می‌فرستند و اعتبار مصرف می‌کنند. در متدهای دفترچه
تلفن و کمپین، `@GroupId` یا `@CampaignId` را با شناسه رشته‌ای برگشتی از عملیات
قبلی جایگزین کنید.

پس از جایگزینی شماره‌ها و متن نمونه، برای ارسال یک متن مشترک از
[send-bulk.sql](examples/v4/send-bulk.sql) استفاده کنید:

```bash
sqlcmd -S . -d YourDatabase -i examples/v4/send-bulk.sql
```

**پیش‌نیاز:** SQL Server 2016 یا جدیدتر، سطح سازگاری دیتابیس حداقل 130 و پشتیبانی
COM ویندوز. بعضی اسکریپت‌ها طبق جدول پایین نسخه بالاتری می‌خواهند. نمونه‌ها
کتابخانه یا ماژول دیگری لازم ندارند.

---

## کدام متد نسخه ۴ را بردارم

<div dir="rtl">

| اگر می‌خواهید… | متد |
|---|---|
| یک متن به چند نفر با شناسه پیگیری بفرستید | `Send` یا `SendBulk` |
| متن یا خط فرستنده هر نفر جدا باشد | `SendMultiple` |
| کد پیامکی یا صوتی بدون قالب اختصاصی بفرستید | `SendOtp` یا `SendVoiceOtp` |
| یک قالب تأییدشده با مقادیر جداگانه بفرستید | `SendTokenSingle` |
| مقادیر قالب با نقطه‌ویرگول جدا شوند | `SendTokenSingleConcatParam` |
| قالب به چند نفر با شناسه پیگیری بفرستید | `SendTokenMulti` |
| گروه‌ها و مخاطبان را مدیریت کنید | `phonebook/*` |
| هزینه کمپین را برآورد و سپس ارسال کنید | `campaign/draft` سپس `campaign/draft/finalize` |

</div>

## متدهای نسخه ۴ — پیشنهادی

<div dir="rtl">

| نمونه | متد سرویس | کار |
|---|---|---|
| [get-account-info.sql](examples/v4/get-account-info.sql) | `POST /GetAccountInfo` | اعتبار و خطوط مجاز کلید |
| [send.sql](examples/v4/send.sql) | `POST /Send` | یک متن به گیرندگان با شناسه پیگیری هر نفر |
| [send-bulk.sql](examples/v4/send-bulk.sql) | `POST /SendBulk` | ساختار درخواست و پاسخ یکسان با Send |
| [send-multiple.sql](examples/v4/send-multiple.sql) | `POST /SendMultiple` | متن و خط فرستنده جدا برای هر گیرنده |
| [send-otp.sql](examples/v4/send-otp.sql) | `POST /SendOtp` | کد ۴ تا ۸ رقمی با پیامک، بدون قالب اختصاصی |
| [send-voice-otp.sql](examples/v4/send-voice-otp.sql) | `POST /SendVoiceOtp` | کد ۴ تا ۸ رقمی با تماس؛ شماره ثابت هم پذیرفته می‌شود |
| [send-token-multi.sql](examples/v4/send-token-multi.sql) | `POST /SendTokenMulti` | یک قالب تأییدشده به چند گیرنده |
| [send-token-single.sql](examples/v4/send-token-single.sql) | `POST /SendTokenSingle` | قالب با پارامترهای جداگانه |
| [send-token-single-get.sql](examples/v4/send-token-single-get.sql) | `GET /SendTokenSingle` | همان، با پارامترهای query |
| [send-token-single-concat-param.sql](examples/v4/send-token-single-concat-param.sql) | `POST /SendTokenSingleConcatParam` | قالب با پارامترهای جداشده با نقطه‌ویرگول |
| [send-token-single-concat-param-get.sql](examples/v4/send-token-single-concat-param-get.sql) | `GET /SendTokenSingleConcatParam` | همان، با کدگذاری UTF-8 در query |
| [get-token.sql](examples/v4/get-token.sql) | `POST /GetToken` | قالب‌ها و وضعیت تأییدشان |
| [status-by-id.sql](examples/v4/status-by-id.sql) | `POST /StatusById` | وضعیت تحویل با شناسه پیام‌ها |
| [status-by-user-trace-id.sql](examples/v4/status-by-user-trace-id.sql) | `POST /StatusByUserTraceId` | وضعیت تحویل با شناسه پیگیری شما |
| [get-inbox.sql](examples/v4/get-inbox.sql) | `POST /GetInbox` | پیام‌های خوانده‌نشده؛ پیام‌های برگشتی خوانده‌شده می‌شوند |
| [phonebook-groups.sql](examples/v4/phonebook-groups.sql) | `POST /phonebook/groups` | فهرست گروه‌های دفترچه تلفن |
| [phonebook-group.sql](examples/v4/phonebook-group.sql) | `POST /phonebook/group` | ساخت گروه |
| [phonebook-group-with-contacts.sql](examples/v4/phonebook-group-with-contacts.sql) | `POST /phonebook/group-with-contacts` | ساخت گروه همراه مخاطبان |
| [phonebook-contacts.sql](examples/v4/phonebook-contacts.sql) | `POST /phonebook/contacts` | افزودن یا به‌روزرسانی مخاطبان گروه |
| [phonebook-contacts-remove.sql](examples/v4/phonebook-contacts-remove.sql) | `POST /phonebook/contacts/remove` | حذف مخاطبان گروه |
| [campaign-draft.sql](examples/v4/campaign-draft.sql) | `POST /campaign/draft` | ساخت پیش‌نویس و برآورد هزینه، بدون ارسال |
| [campaign-draft-finalize.sql](examples/v4/campaign-draft-finalize.sql) | `POST /campaign/draft/finalize` | نهایی‌سازی پیش‌نویس برای ارسال |
| [campaign-submit.sql](examples/v4/campaign-submit.sql) | `POST /campaign/submit` | ساخت و نهایی‌سازی کمپین در یک درخواست |
| [campaign-get.sql](examples/v4/campaign-get.sql) | `POST /campaign/get` | پیشرفت و هزینه‌های کمپین |
| [campaign-search.sql](examples/v4/campaign-search.sql) | `POST /campaign/search` | جست‌وجوی صفحه‌بندی‌شده کمپین‌ها |
| [campaign-recipients.sql](examples/v4/campaign-recipients.sql) | `POST /campaign/recipients` | گیرندگان کمپین و وضعیتشان، با صفحه‌بندی |

</div>

در نسخه ۴، `Send` و `SendBulk` هر دو POST هستند و ساختار درخواست و پاسخ یکسانی
دارند. هر دو چند گیرنده و شناسه پیگیری جدا برای هر نفر می‌پذیرند؛ مستندات به‌جز
مسیر نشانی، تفاوت رفتاری دیگری تعریف نکرده است.

### درخواست و پاسخ نسخه ۴

نشانی پایه عملیاتی `https://www.payam-resan.com/uapi/v4` است. در JSON متدهای
POST از `apiKey`، `templateKey`، `destination` و `p1` تا `p10` یا `p` استفاده
کنید. دو نمونه GET از `ApiKey`، `TemplateKey`، `Destination` و `P1` تا `P10`
یا `P` استفاده می‌کنند. POST ترجیح دارد تا کلید و مقادیر قالب در نشانی و لاگ
قرار نگیرند. تمام نمونه‌ها هدر `source-app: fsc-tsql` را می‌فرستند.

پیش از خواندن `success`، `errorCode`، `error`، `moreInfo` و `result`، معتبر بودن
JSON و پاکت پاسخ را بررسی کنید. HTTP `200` به‌تنهایی موفقیت نیست؛ خطای HTTP `429`
و دیگر خطاهای HTTP ممکن است پاکت معمول را نداشته باشند. کد خطای API برابر `20`
با نام `OtpApiLimitReached` یعنی سهمیه روزانه یا شبانه OTP حساب تمام شده و با
محدودیت نرخ درخواست و HTTP `429` متفاوت است.

شناسه پیام، پیگیری، گروه و کمپین **رشته** هستند؛ آرایه‌های `ids` و `userTraceIds`
هم رشته می‌گیرند. آن‌ها را به عدد تبدیل نکنید. هرجا ورودی `userTraceId` وجود
دارد آن را بفرستید و پس از timeout یا نتیجه نامعلوم، پیش از ارسال مجدد با
`StatusByUserTraceId` استعلام کنید. دو متد قالب تکی شناسه پیگیری نمی‌گیرند؛
در صورت نیاز از `SendTokenMulti` با یک گیرنده استفاده کنید. `GetToken` فهرست
قالب‌ها را می‌دهد و توکن ورود تولید نمی‌کند. وضعیت قالب: `1` در انتظار، `2`
تأییدشده، `3` ردشده و `4` رد قطعی است.

کلید قالب تأییدشده را از `GetToken` بگیرید. `SendTokenSingleConcatParam` مقادیر
را به ترتیب شماره جایگاه با `;` در یک رشته `p` می‌گیرد؛ نام همین پارامتر در GET
برابر `P` است. `SendTokenMulti` آرایه‌ای از رشته‌ها را به همین ترتیب می‌پذیرد
و `SendTokenSingle` از `p1` تا `p10` استفاده می‌کند.

شماره گیرنده بدون صفر ابتدایی، مانند `9121112222` یا `989121112222` است.
`SendVoiceOtp` شماره ثابت هم می‌پذیرد. وضعیت‌های تحویل `0`، `1`، `2`، `3` و `10`
هنوز در جریان‌اند؛ چند دقیقه بعد دوباره استعلام کنید. کد `8` یعنی شناسه در حساب
نیست. بر اساس `statusCode` تصمیم بگیرید، نه متن وضعیت. پیام‌های ورودی را سریع
ذخیره کنید؛ `GetInbox` پیام‌های برگشتی را خوانده‌شده می‌کند. نام فیلد فرستنده
`from` است.

### دفترچه تلفن و کمپین نسخه ۴

مخاطبان با `mobile` تطبیق داده می‌شوند. افزودن شماره موجود، مشخصاتش را به‌روز
می‌کند؛ برای تغییر شماره، شماره جدید را اضافه و پس از موفقیت، قبلی را حذف کنید.
حتی اگر `success` درست بود، `errors` هر ردیف را بررسی کنید. فهرست گروه‌ها فقط
مشخصات و تعداد مخاطبان را می‌دهد؛ مستندات متدی برای فهرست جزئیات مخاطبان ندارد.

زمان‌ها به وقت محلی تهران (`UTC+03:30`) و بدون `Z` یا offset هستند. برای فیلدهای
`date-time-local` از `YYYY-MM-DDTHH:mm:ss` با بخش اعشاری اختیاری ثانیه استفاده
کنید؛ قالب `time` پیام ورودی `yyyy-MM-dd HH:mm:ss` است. مقدار `sendTime: null`
یعنی ارسال فوری. پیش‌نویس فقط هزینه را برآورد می‌کند و نهایی‌سازی باعث ارسال
می‌شود. شکست نهایی‌سازی پیش‌نویس را نگه می‌دارد؛ شکست `campaign/submit` پیش‌نویس
تازه را حذف می‌کند.

جست‌وجو و گیرندگان کمپین با `page: 1` تا `totalPages` و فیلدهای `items` و
`totalCount` صفحه‌بندی می‌شوند؛ اندازه صفحه را سرور تعیین می‌کند. دریافت
گیرندگان را پس از `recipientsSeeded: true` انجام دهید. وضعیت گیرنده کمپین جدول
کد جداگانه‌ای از وضعیت تحویل پیام دارد. مبلغ‌ها به ریال‌اند؛ `reducedCredit`
مبلغ کسرشده منهای برگشتی است. `createdAt` زمان ساخت کمپین است، نه زمان درخواستی
ارسال. خالی بودن `scheduledAt` را به معنی ارسال فوری نگیرید؛ وضعیت کمپین را
هم ببینید. پایان پردازش به معنی تحویل همه پیام‌ها نیست. جست‌وجو، کمپین‌های
ساخته‌شده با API را نشان می‌دهد، نه لزوماً کمپین‌های ساخته‌شده در پنل حساب.

### محیط آزمایشی نسخه ۴

از نمونه یک کپی بگیرید و پیشوند نشانی عملیاتی را با
`https://www.payam-resan.com/uapi/v4/sandbox` جایگزین کنید؛ مسیر متد را نگه دارید.
محیط آزمایشی پیام واقعی نمی‌فرستد و اعتباری کم نمی‌کند. `SendMultiple` در آن
پشتیبانی نمی‌شود؛ HTTP `404` یا `405` موفقیت بررسی نیست. دیگر پاسخ‌های ناموفق
HTTP یا پاکت پاسخ نامعتبر و خالی هم شکست محسوب می‌شوند. نتیجه محیط آزمایشی،
اعتبار کلید، مجوز یا تحویل در محیط عملیاتی را ثابت نمی‌کند.

---

## متدهای نسخه ۳ — مرجع سازگاری

برای اتصال‌های موجود، نشانی پایه همان `https://www.payam-resan.com/api/V3`
است. با [account-info.sql](examples/v3/account-info.sql) اعتبار و خطوط را ببینید.

<div dir="rtl">

| نمونه | متد سرویس | کار |
|---|---|---|
| [account-info.sql](examples/v3/account-info.sql) | `POST /AccountInfo` | اعتبار و خطوط فعال |
| [send.sql](examples/v3/send.sql) | `GET /Send` | یک متن به یک یا چند شماره |
| [send-bulk.sql](examples/v3/send-bulk.sql) | `POST /SendBulk` | یک متن به چند گیرنده با شناسه پیگیری |
| [send-multiple.sql](examples/v3/send-multiple.sql) | `POST /SendMultiple` | متن جدا برای هر گیرنده |
| [send-token-single.sql](examples/v3/send-token-single.sql) | `POST /SendTokenSingle` | ارسال قالب به یک شماره |
| [send-token-single-get.sql](examples/v3/send-token-single-get.sql) | `GET /SendTokenSingle` | همان، با GET |
| [send-token-single-concat-param.sql](examples/v3/send-token-single-concat-param.sql) | `POST /SendTokenSingleConcatParam` | مقادیر قالب با ; در p |
| [send-token-single-concat-param-get.sql](examples/v3/send-token-single-concat-param-get.sql) | `GET /SendTokenSingleConcatParam` | همان، با GET و کدگذاری UTF-8 |
| [send-token-multi.sql](examples/v3/send-token-multi.sql) | `POST /SendTokenMulti` | یک قالب به چند گیرنده |
| [token-list.sql](examples/v3/token-list.sql) | `POST /TokenList` | قالب‌ها و وضعیت تأییدشان |
| [status-by-id.sql](examples/v3/status-by-id.sql) | `POST /StatusById` | وضعیت تحویل با شناسه سامانه |
| [status-by-user-trace-id.sql](examples/v3/status-by-user-trace-id.sql) | `POST /StatusByUserTraceId` | وضعیت تحویل با شناسه خودتان |
| [get-inbox.sql](examples/v3/get-inbox.sql) | `POST /GetInbox` | دریافت و حذف پیام‌های فعلی صندوق ورودی |

</div>

نسخه ۳ از `ApiKey`، `Success`، `ErrorCode`، `Error` و `Result` استفاده می‌کند و
شناسه‌های پیام و پیگیری عدد هستند. همه عملیات پاسخ‌های `200`، `429` و `default`
را مستند کرده‌اند؛ خطای HTTP ممکن است پاکت معمول را نداشته باشد. پیش از خواندن
نتیجه، JSON و `Success` را اعتبارسنجی کنید. سقف گیرندگان هر درخواست `SendBulk`،
`SendMultiple` و `SendTokenMulti` برابر ۹۹ است. برای متن آزاد، POST `SendBulk`
به GET `Send` ترجیح دارد. `Send` و دو متد قالب تکی ورودی شناسه پیگیری ندارند.
وضعیت قالب `2` یعنی قابل ارسال.

درخواست‌های نسخه ۳ هم هدر `source-app: fsc-tsql` دارند. هنگام تغییر اتصال،
بزرگی و کوچکی نام فیلدها و نوع شناسه‌های هر نسخه را جداگانه رعایت کنید.

فیلد فرستنده صندوق ورودی نسخه ۳ `Form` است. `GetInbox` تمام پیام‌های فعلی را
می‌گیرد و پیام‌های برگشتی را برای همیشه حذف می‌کند؛ فراخوانی بعدی آن‌ها را
برنمی‌گرداند. سریع ذخیره‌شان کنید؛ rollback ذخیره محلی، پیام مصرف‌شده در سرویس
را برنمی‌گرداند.

برای بررسی بدون ارسال، از نمونه کپی بگیرید و `V3` در نشانی را با `V3SandBox`
عوض کنید. `TokenList` در آن ارائه نمی‌شود. شبیه‌ساز نسخه ۳ هر کلیدی را می‌پذیرد،
اعتبار `1234567` و خطوط ساختگی برمی‌گرداند؛ موفقیت آن کلید عملیاتی را تأیید نمی‌کند.

## الگوی صندوق خروجی نسخه ۳

فرستنده موجود در این مخزن از نسخه ۳ استفاده می‌کند. منطق کسب‌وکار با
`dbo.QueueSms` یک ردیف درج می‌کند؛ SQL Agent فرستنده پاورشل را بیرون از تراکنش
کسب‌وکار اجرا می‌کند. کلید جدول همان `UserTraceId` نسخه ۳ است و پس از نتیجه
نامعلوم، استعلام وضعیت با همان شناسه ممکن می‌شود.

<div dir="rtl">

| فایل | کار |
|---|---|
| [01-schema.sql](outbox/01-schema.sql) | جدول تنظیمات و صندوق خروجی |
| [02-queue-sms.sql](outbox/02-queue-sms.sql) | پروسیجر صف؛ تماس HTTP ندارد |
| [03-send-outbox.ps1](outbox/03-send-outbox.ps1) | فرستنده `SendMultiple` نسخه ۳، برای اجرای Agent هر یک دقیقه |

</div>

ارسال ممکن است تا یک دقیقه دیرتر انجام شود. SQL Server Express فاقد SQL Agent
است و زمان‌بند بیرونی لازم دارد. فرستنده از `System.Data.SqlClient` استفاده
می‌کند و ماژول پاورشل نمی‌خواهد؛ برای Windows PowerShell 5.1 باید BOM فایل UTF-8
حفظ شود. پس از ارسال نامعلوم، پیش از تلاش دوباره `StatusByUserTraceId` را بپرسید.

---

## پیش‌نیاز نسخه SQL Server

پایه هر دو نسخه SQL Server 2016 با سطح سازگاری 130 است. این اسکریپت‌ها نسخه
بالاتری می‌خواهند:

<div dir="rtl">

| نسخه API | فایل‌ها | حداقل SQL Server | دلیل |
|---|---|---|---|
| V4 | [status-by-id.sql](examples/v4/status-by-id.sql)، [status-by-user-trace-id.sql](examples/v4/status-by-user-trace-id.sql) | 2017 | ساخت آرایه شناسه رشته‌ای با `STRING_AGG` |
| V4 | [send-token-single-concat-param-get.sql](examples/v4/send-token-single-concat-param-get.sql) | 2019 | بایت‌های UTF-8 برای percent-encode |
| V3 | [status-by-id.sql](examples/v3/status-by-id.sql)، [status-by-user-trace-id.sql](examples/v3/status-by-user-trace-id.sql) | 2017 | ساخت آرایه شناسه عددی با `STRING_AGG` |
| V3 | [send.sql](examples/v3/send.sql)، [send-token-single-concat-param-get.sql](examples/v3/send-token-single-concat-param-get.sql) | 2019 | بایت‌های UTF-8 برای percent-encode |

</div>

نمونه GET قالب تکی با پارامترهای جداگانه فقط مقدار ASCII دارد و به SQL Server
2016 نیاز دارد. برای مقدار فارسی، POST یا الگوی UTF-8 نمونه GET با پارامترهای
به‌هم‌پیوسته را به کار ببرید.

## استفاده از نمونه‌ها در پروژه خودتان

اسکریپت دلخواه را کپی کنید؛ هر نمونه مستقل است و کلید را از
`dbo.PayamResanSettings` می‌خواند. `FOR JSON` را برای شیء، `JSON_QUERY` را برای
آرایه داخلی و `STRING_ESCAPE` را هنگام ساخت آرایه رشته‌ها نگه دارید. پاسخ را با
`sp_OAMethod @Object, N'responseText', @Response OUTPUT` بخوانید؛ خواندن متن
پاسخ با `sp_OAGetProperty` ممکن است رشته بلند را ببرد.

نحو نمونه‌ها با پارسر ScriptDom مایکروسافت بررسی می‌شود. در این بررسی نمونه‌ها
روی SQL Server اجرا نمی‌شوند؛ فراخوانی COM، شبکه و رفتار سرویس باید روی نمونه
ویندوزی مقصد بررسی شوند.

## امنیت کلید

کلید API یک راز است. آن را در جدول تنظیمات با دسترسی محدود نگه دارید و فقط
به حساب اجرایی دسترسی لازم را بدهید. کلید واقعی را در سورس‌کنترل یا متن
پروسیجر نگذارید. POST را ترجیح دهید تا کلید در لاگ نشانی نرود. اگر کلید افشا
شد، آن را در پنل باطل کنید و کلید تازه بگیرید.

## ساختار

<div dir="rtl">

| مسیر | چیست |
|---|---|
| [examples/v4/](examples/v4/) | ۲۶ نمونه مستقل عملیات نسخه ۴؛ نسخه پیشنهادی |
| [examples/v3/](examples/v3/) | ۱۳ نمونه عملیات نسخه ۳ برای سازگاری |
| [outbox/](outbox/) | جدول صف، پروسیجر و فرستنده پاورشل نسخه ۳ |

</div>

پوشه‌های نسخه‌دار، ساختار درخواست و پاسخ هر نسخه API را جدا نگه می‌دارند.

## مستندات و پشتیبانی

راهنمای کامل وب‌سرویس در [docs.payam-resan.com](https://docs.payam-resan.com)
است. توصیف ماشین‌خوان OpenAPI هم در
[sms-webservice-spec](https://github.com/Mojeshahr/sms-webservice-spec).

سؤال یا خطایی هست؟ [issue باز کنید](https://github.com/Mojeshahr/tsql-sms-webservice/issues)
یا با [پشتیبانی](https://payam-resan.com) تماس بگیرید.

## مجوز

منتشرشده با مجوز MIT. متن کامل در [`LICENSE`](LICENSE).

<br>
<div align="center">
  <sub>
    <img src=".github/assets/logo.svg" width="16" height="16" alt="" align="top">
    &nbsp;<b>پنل پیامکی پیام رسان - موج شهر</b>&nbsp;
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
