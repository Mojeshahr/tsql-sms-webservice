-- V4 POST /StatusByUserTraceId
-- شناسه‌های درخواست و پاسخ رشته‌اند؛ تصمیم‌گیری بر اساس statusCode است.
-- کف نسخه SQL Server 2017 است؛ پیش‌نیازها و جدول تنظیمات در README آمده.

-- docs:start
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);

DECLARE @Ids TABLE (userTraceId nvarchar(100));
INSERT INTO @Ids (userTraceId) VALUES (N'1001'), (N'1002');

DECLARE @Payload nvarchar(max) = (
    SELECT @ApiKey AS apiKey,
           JSON_QUERY(CONCAT(N'[', (SELECT STRING_AGG(CAST(N'"' + STRING_ESCAPE(userTraceId, 'json') + N'"' AS nvarchar(max)), N',') FROM @Ids), N']')) AS userTraceIds
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
);

DECLARE @Object int, @Status int, @Response nvarchar(max);

EXEC @Status = sp_OACreate N'MSXML2.ServerXMLHTTP.6.0', @Object OUTPUT;
IF @Status <> 0 THROW 50000, N'ساخت شیء HTTP ناموفق بود. Ole Automation Procedures روشن است؟', 1;

EXEC sp_OAMethod @Object, N'open', NULL, N'POST',
     N'https://www.payam-resan.com/uapi/v4/StatusByUserTraceId', N'false';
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

-- کد ۸ یعنی شناسه در حساب نیست؛ فقط در این حالت می‌توان ارسال ثبت‌نشده را دوباره فرستاد.
-- کدهای در حال پردازش را پس از چند دقیقه دوباره استعلام کنید.
SELECT id, userTraceId, statusCode, [status], rejectionReason,
       CASE WHEN statusCode IN (0, 1, 2, 3, 10) THEN 1 ELSE 0 END AS AskAgainLater
FROM OPENJSON(@Response, N'$.result')
     WITH (id nvarchar(max) N'$.id',
           userTraceId nvarchar(max) N'$.userTraceId',
           statusCode int N'$.statusCode',
           [status] nvarchar(max) N'$.status',
           rejectionReason nvarchar(max) N'$.rejectionReason');
-- docs:end
