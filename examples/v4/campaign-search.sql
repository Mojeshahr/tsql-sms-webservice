-- V4 POST /campaign/search
-- کمپین‌های ساخته‌شده با API؛ state: ۱ در جریان، ۲ نیازمند بررسی، ۳ پایان‌یافته، NULL همه. زمان‌ها به وقت تهران است.
-- کف نسخه SQL Server 2016 است؛ پیش‌نیازها و جدول تنظیمات در README آمده.

-- docs:start
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);

-- page از ۱ تا totalPages؛ اندازه صفحه را سرور تعیین می‌کند.
DECLARE @Payload nvarchar(max) = (
    SELECT @ApiKey AS apiKey,
           CAST(NULL AS nvarchar(100)) AS titleContains,
           CAST(NULL AS nvarchar(100)) AS noteContains,
           CAST(NULL AS int) AS state,
           CAST(NULL AS nvarchar(40)) AS createdFrom,
           CAST(NULL AS nvarchar(40)) AS createdTo,
           1 AS page
    FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER
);

DECLARE @Object int, @Status int, @Response nvarchar(max);

EXEC @Status = sp_OACreate N'MSXML2.ServerXMLHTTP.6.0', @Object OUTPUT;
IF @Status <> 0 THROW 50000, N'ساخت شیء HTTP ناموفق بود. Ole Automation Procedures روشن است؟', 1;

EXEC sp_OAMethod @Object, N'open', NULL, N'POST',
     N'https://www.payam-resan.com/uapi/v4/campaign/search', N'false';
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

SELECT [page], [totalPages], [totalCount]
FROM OPENJSON(@Response, N'$.result')
     WITH ([page] int N'$.page',
           [totalPages] int N'$.totalPages',
           [totalCount] int N'$.totalCount');

SELECT [campaignId], [title], [note], [sender], [text], [createdAt], [scheduledAt], [status], [statusTitle], [recipientsSeeded], [total], [processed], [percent], [reducedCredit]
FROM OPENJSON(@Response, N'$.result.items')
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
-- docs:end
