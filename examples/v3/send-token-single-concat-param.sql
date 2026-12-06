-- SendTokenSingleConcatParam - ارسال قالب به یک شماره، با بدنه JSON.
--
-- مقادیر پارامترهای قالب به ترتیب با ; در p جدا می‌شوند.
-- این نمونه از قالب postcode با دو مقدار استفاده می‌کند.
-- کف نسخه SQL Server 2016 است؛ پیش‌نیازها در README آمده.

-- docs:start
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);

DECLARE @Payload nvarchar(max) = (
    SELECT @ApiKey AS ApiKey,
           N'postcode' AS TemplateKey,
           CAST(9121112222 AS bigint) AS Destination,
           N'BARCODE-AAA;شیراز' AS p
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
);

DECLARE @Object int, @Status int, @Response nvarchar(max);

EXEC @Status = sp_OACreate N'MSXML2.ServerXMLHTTP.6.0', @Object OUTPUT;
IF @Status <> 0 THROW 50000, N'ساخت شیء HTTP ناموفق بود. Ole Automation Procedures روشن است؟', 1;

EXEC sp_OAMethod @Object, N'open', NULL, N'POST',
     N'https://www.payam-resan.com/api/V3/SendTokenSingleConcatParam', N'false';
EXEC sp_OAMethod @Object, N'setRequestHeader', NULL,
     N'Content-Type', N'application/json; charset=utf-8';
EXEC sp_OAMethod @Object, N'setRequestHeader', NULL,
     N'source-app', N'fsc-tsql';
EXEC sp_OAMethod @Object, N'send', NULL, @Payload;

EXEC sp_OAMethod @Object, N'responseText', @Response OUTPUT;
EXEC sp_OADestroy @Object;

IF ISNULL(ISJSON(@Response), 0) <> 1
    THROW 50000, N'پاسخ وب‌سرویس JSON معتبر نیست.', 1;

IF NOT EXISTS (SELECT 1 FROM OPENJSON(@Response) WHERE [key] = N'Success' AND [type] = 3)
    THROW 50000, N'ساختار پاسخ وب‌سرویس معتبر نیست.', 1;

IF JSON_VALUE(@Response, N'$.Success') <> N'true'
BEGIN
    DECLARE @Error nvarchar(400) = CONCAT(
        N'ناموفق. کد ', JSON_VALUE(@Response, N'$.ErrorCode'),
        N': ', JSON_VALUE(@Response, N'$.Error'));
    THROW 50000, @Error, 1;
END;

-- این متد UserTraceId در ورودی ندارد، پس در پاسخ NULL برمی‌گردد. اگر شناسه
-- پی‌گیری لازم دارید، SendTokenMulti را حتی برای یک گیرنده هم می‌شود به کار برد.
SELECT Id, Sender, FinalText
FROM OPENJSON(@Response, N'$.Result')
     WITH (Id bigint N'$.Id',
           Sender bigint N'$.Sender',
           FinalText nvarchar(max) N'$.FinalText');
-- docs:end
