-- V4 POST /phonebook/contacts
-- افزودن یا به‌روزرسانی با mobile؛ برای تغییر شماره، شماره جدید را اضافه و پس از موفقیت قبلی را حذف کنید.
-- کف نسخه SQL Server 2016 است؛ پیش‌نیازها و جدول تنظیمات در README آمده.

-- docs:start
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);

-- شناسه برگشتی از ساخت گروه یا phonebook/groups را جایگزین کنید.
DECLARE @GroupId nvarchar(100) = N'GROUP_ID';

DECLARE @Contacts TABLE (mobile bigint, firstName nvarchar(100), lastName nvarchar(100));
INSERT INTO @Contacts (mobile, firstName, lastName)
VALUES (9121112222, N'علی', N'احمدی');

DECLARE @Payload nvarchar(max) = (
    SELECT @ApiKey AS apiKey,
           @GroupId AS groupId,
           (SELECT mobile, firstName, lastName FROM @Contacts FOR JSON PATH) AS contacts
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
);

DECLARE @Object int, @Status int, @Response nvarchar(max);

EXEC @Status = sp_OACreate N'MSXML2.ServerXMLHTTP.6.0', @Object OUTPUT;
IF @Status <> 0 THROW 50000, N'ساخت شیء HTTP ناموفق بود. Ole Automation Procedures روشن است؟', 1;

EXEC sp_OAMethod @Object, N'open', NULL, N'POST',
     N'https://www.payam-resan.com/uapi/v4/phonebook/contacts', N'false';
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

SELECT [groupId], [message]
FROM OPENJSON(@Response, N'$.result')
     WITH ([groupId] nvarchar(max) N'$.groupId',
           [message] nvarchar(max) N'$.message');

SELECT [index], title, problems
FROM OPENJSON(@Response, N'$.result.errors')
     WITH ([index] nvarchar(max) N'$.index',
           title nvarchar(max) N'$.title',
           problems nvarchar(max) N'$.problems' AS JSON);

IF EXISTS (SELECT 1 FROM OPENJSON(@Response, N'$.result.errors'))
    THROW 50000, N'برخی مخاطبان ذخیره نشدند؛ خطاهای هر ردیف را بررسی کنید.', 1;
-- docs:end
