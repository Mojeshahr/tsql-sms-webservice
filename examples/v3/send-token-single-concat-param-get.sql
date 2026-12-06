-- SendTokenSingleConcatParam با GET - ورودی در نشانی.
--
-- مقادیر پارامترهای قالب به ترتیب با ; در p جدا می‌شوند.
-- هر مقدار query فقط یک بار از روی بایت‌های UTF-8 percent-encode می‌شود.
-- این الگو مانند send.sql به SQL Server 2019 و collation از نوع UTF-8 نیاز دارد.
-- واریانت POST کوتاه‌تر است و کلید و مقادیر قالب را در نشانی قرار نمی‌دهد.
--
-- پیش‌نیازها و جدول dbo.PayamResanSettings در README آمده.

-- docs:start
DECLARE @ApiKey nvarchar(100) = (SELECT TOP (1) ApiKey FROM dbo.PayamResanSettings);

DECLARE @Parameters TABLE (
    Position int NOT NULL,
    Name nvarchar(20) NOT NULL,
    Value nvarchar(max) NOT NULL
);

INSERT INTO @Parameters (Position, Name, Value)
VALUES (1, N'ApiKey', @ApiKey),
       (2, N'TemplateKey', N'postcode'),
       (3, N'Destination', N'9121112222'),
       (4, N'p', N'BARCODE-AAA;شیراز');

DECLARE @Url nvarchar(max) = N'https://www.payam-resan.com/api/V3/SendTokenSingleConcatParam';
DECLARE @ParameterIndex int = 1;

WHILE @ParameterIndex <= 4
BEGIN
    DECLARE @Name nvarchar(20), @Value nvarchar(max);
    SELECT @Name = Name, @Value = Value
    FROM @Parameters
    WHERE Position = @ParameterIndex;

    DECLARE @Bytes varbinary(max) =
        CONVERT(varbinary(max), CONVERT(varchar(max), @Value COLLATE Latin1_General_100_CI_AI_SC_UTF8));

    DECLARE @Encoded nvarchar(max) = N'', @Position int = 1;
    WHILE @Position <= DATALENGTH(@Bytes)
    BEGIN
        SET @Encoded = @Encoded + N'%' + CONVERT(char(2), SUBSTRING(@Bytes, @Position, 1), 2);
        SET @Position = @Position + 1;
    END;

    SET @Url = @Url + CASE WHEN @ParameterIndex = 1 THEN N'?' ELSE N'&' END
        + @Name + N'=' + @Encoded;
    SET @ParameterIndex = @ParameterIndex + 1;
END;

DECLARE @Object int, @Status int, @Response nvarchar(max);

EXEC @Status = sp_OACreate N'MSXML2.ServerXMLHTTP.6.0', @Object OUTPUT;
IF @Status <> 0 THROW 50000, N'ساخت شیء HTTP ناموفق بود. Ole Automation Procedures روشن است؟', 1;

EXEC sp_OAMethod @Object, N'open', NULL, N'GET', @Url, N'false';
EXEC sp_OAMethod @Object, N'setRequestHeader', NULL,
     N'source-app', N'fsc-tsql';
EXEC sp_OAMethod @Object, N'send';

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

SELECT Id, FinalText
FROM OPENJSON(@Response, N'$.Result')
     WITH (Id bigint N'$.Id',
           FinalText nvarchar(max) N'$.FinalText');
-- docs:end
