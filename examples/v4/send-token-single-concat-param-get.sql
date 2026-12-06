-- V4 GET /SendTokenSingleConcatParam
-- query با P بزرگ؛ هر مقدار، از جمله فارسی و ;، یک بار از بایت UTF-8 encode می‌شود. POST ترجیح دارد.
-- کف نسخه SQL Server 2019 است؛ پیش‌نیازها و جدول تنظیمات در README آمده.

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
       (4, N'P', N'BARCODE-AAA;شیراز');

DECLARE @Url nvarchar(max) = N'https://www.payam-resan.com/uapi/v4/SendTokenSingleConcatParam';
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
