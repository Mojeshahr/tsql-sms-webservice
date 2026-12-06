-- V4 POST /SendVoiceOtp
-- کد ۴ تا ۸ رقمی با تماس؛ شماره ثابت هم پذیرفته می‌شود. repeat هزینه را افزایش می‌دهد.
-- کف نسخه SQL Server 2016 است؛ پیش‌نیازها و جدول تنظیمات در README آمده.

-- docs:start
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);

DECLARE @Payload nvarchar(max) = (
    SELECT @ApiKey AS apiKey,
           CAST(9121112222 AS bigint) AS destination,
           N'123456' AS code,
           N'1001' AS userTraceId,
           CAST(0 AS bit) AS [repeat]
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
);

DECLARE @Object int, @Status int, @Response nvarchar(max);

EXEC @Status = sp_OACreate N'MSXML2.ServerXMLHTTP.6.0', @Object OUTPUT;
IF @Status <> 0 THROW 50000, N'ساخت شیء HTTP ناموفق بود. Ole Automation Procedures روشن است؟', 1;

EXEC sp_OAMethod @Object, N'open', NULL, N'POST',
     N'https://www.payam-resan.com/uapi/v4/SendVoiceOtp', N'false';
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

IF NOT EXISTS (SELECT 1 FROM OPENJSON(@Response) WHERE [key] = N'result' AND [type] = 4)
    THROW 50000, N'ساختار نتیجه وب‌سرویس معتبر نیست.', 1;

SELECT [userTraceId], [id], [parts], [credit], [sender], [finalText]
FROM OPENJSON(@Response, N'$.result')
     WITH ([userTraceId] nvarchar(max) N'$.userTraceId',
           [id] nvarchar(max) N'$.id',
           [parts] int N'$.parts',
           [credit] decimal(28, 8) N'$.credit',
           [sender] bigint N'$.sender',
           [finalText] nvarchar(max) N'$.finalText');
-- docs:end
