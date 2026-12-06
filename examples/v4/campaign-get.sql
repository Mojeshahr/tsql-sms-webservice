-- V4 POST /campaign/get
-- پیشرفت و هزینه خالص کمپین به ریال؛ پایان پردازش به معنی تحویل به همه نیست.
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
     N'https://www.payam-resan.com/uapi/v4/campaign/get', N'false';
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

SELECT [campaignId], [title], [note], [sender], [text], [createdAt], [scheduledAt], [status], [statusTitle], [recipientsSeeded], [total], [processed], [percent], [reducedCredit]
FROM OPENJSON(@Response, N'$.result')
     WITH ([campaignId] nvarchar(max) N'$.campaignId',
           [title] nvarchar(max) N'$.title',
           [note] nvarchar(max) N'$.note',
           [sender] bigint N'$.sender',
           [text] nvarchar(max) N'$.text',
           [createdAt] nvarchar(40) N'$.createdAt',
           [scheduledAt] nvarchar(40) N'$.scheduledAt',
           [status] int N'$.status',
           [statusTitle] nvarchar(max) N'$.statusTitle',
           [recipientsSeeded] bit N'$.recipientsSeeded',
           [total] int N'$.total',
           [processed] int N'$.processed',
           [percent] int N'$.percent',
           [reducedCredit] bigint N'$.reducedCredit');

-- وضعیت گیرندگان کمپین جدول جداگانه‌ای از وضعیت تحویل پیام دارد.
SELECT [status], [title], [count]
FROM OPENJSON(@Response, N'$.result.statusCounts')
     WITH ([status] int N'$.status',
           [title] nvarchar(max) N'$.title',
           [count] int N'$.count');
-- docs:end
