-- V4 POST /campaign/draft/finalize
-- نهایی‌سازی پیش‌نویس برای ارسال؛ شکست این متد پیش‌نویس را نگه می‌دارد.
-- کف نسخه SQL Server 2016 است؛ پیش‌نیازها و جدول تنظیمات در README آمده.

-- docs:start
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);

-- شناسه برگشتی از campaign/draft یا campaign/submit را جایگزین کنید.
DECLARE @CampaignId nvarchar(100) = N'CAMPAIGN_ID';

DECLARE @Payload nvarchar(max) = (
    SELECT @ApiKey AS apiKey, @CampaignId AS campaignId
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
);

DECLARE @Object int, @Status int, @Response nvarchar(max);

EXEC @Status = sp_OACreate N'MSXML2.ServerXMLHTTP.6.0', @Object OUTPUT;
IF @Status <> 0 THROW 50000, N'ساخت شیء HTTP ناموفق بود. Ole Automation Procedures روشن است؟', 1;

EXEC sp_OAMethod @Object, N'open', NULL, N'POST',
     N'https://www.payam-resan.com/uapi/v4/campaign/draft/finalize', N'false';
EXEC sp_OAMethod @Object, N'setRequestHeader', NULL,
     N'Content-Type', N'application/json; charset=utf-8';
EXEC sp_OAMethod @Object, N'setRequestHeader', NULL,
     N'source-app', N'fsc-tsql';
EXEC sp_OAMethod @Object, N'send', NULL, @Payload;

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

IF NOT EXISTS (SELECT 1 FROM OPENJSON(@Response) WHERE [key] = N'result' AND [type] = 5)
    THROW 50000, N'ساختار نتیجه وب‌سرویس معتبر نیست.', 1;

-- خالی بودن scheduledAt به‌تنهایی زمان ارسال را مشخص نمی‌کند؛ وضعیت را هم بررسی کنید.
SELECT [campaignId], [status], [statusTitle], [scheduledAt]
FROM OPENJSON(@Response, N'$.result')
     WITH ([campaignId] nvarchar(max) N'$.campaignId',
           [status] int N'$.status',
           [statusTitle] nvarchar(max) N'$.statusTitle',
           [scheduledAt] nvarchar(40) N'$.scheduledAt');
-- docs:end
