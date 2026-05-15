-- ============================================================
-- Audit Event Console — SQL Server Schema & Stored Procedures
-- ============================================================

USE master;
GO

IF DB_ID('AuditEventDb') IS NULL
    CREATE DATABASE AuditEventDb;
GO

USE AuditEventDb;
GO

-- ============================================================
-- 1. AuditEvents table
-- ============================================================

IF OBJECT_ID('dbo.AuditEvents', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.AuditEvents
    (
        EventId       BIGINT          NOT NULL IDENTITY(1,1),
        OccurredUtc   DATETIME2(0)    NOT NULL,
        Username      NVARCHAR(50)    NULL,
        SourceIp      VARCHAR(45)     NOT NULL,   -- IPv4 (max 15 chars) or IPv6 (max 45 chars)
        EventType     NVARCHAR(20)    NOT NULL,
        Outcome       NVARCHAR(10)    NOT NULL,
        Message       NVARCHAR(400)   NULL,
        CreatedUtc    DATETIME2(0)    NOT NULL
                      CONSTRAINT DF_AuditEvents_CreatedUtc DEFAULT (SYSUTCDATETIME()),

        CONSTRAINT PK_AuditEvents PRIMARY KEY CLUSTERED (EventId),

        CONSTRAINT CK_AuditEvents_EventType
            CHECK (EventType IN ('LOGIN', 'TOKEN_VALIDATION', 'PASSWORD_RESET')),

        CONSTRAINT CK_AuditEvents_Outcome
            CHECK (Outcome IN ('SUCCESS', 'FAIL')),

        CONSTRAINT CK_AuditEvents_SourceIp_Length
            CHECK (LEN(SourceIp) BETWEEN 7 AND 45),

        CONSTRAINT CK_AuditEvents_Message_Length
            CHECK (Message IS NULL OR LEN(Message) <= 400),

        CONSTRAINT CK_AuditEvents_Username_Length
            CHECK (Username IS NULL OR LEN(Username) <= 50)
    );

    -- Primary search path: filter/sort by OccurredUtc, include all display columns
    CREATE NONCLUSTERED INDEX IX_AuditEvents_OccurredUtc
        ON dbo.AuditEvents (OccurredUtc DESC)
        INCLUDE (Username, SourceIp, EventType, Outcome, Message);

    -- Secondary: Outcome + EventType filter combinations
    CREATE NONCLUSTERED INDEX IX_AuditEvents_Outcome_EventType
        ON dbo.AuditEvents (Outcome, EventType, OccurredUtc DESC)
        INCLUDE (Username, SourceIp, Message);

    PRINT 'Table dbo.AuditEvents created.';
END
ELSE
    PRINT 'Table dbo.AuditEvents already exists — skipped.';
GO

-- ============================================================
-- 2. Stored procedure — Insert
-- ============================================================

CREATE OR ALTER PROCEDURE dbo.usp_AuditEvent_Insert
(
    @OccurredUtc   DATETIME2(0),
    @Username      NVARCHAR(50)  = NULL,
    @SourceIp      VARCHAR(45),
    @EventType     NVARCHAR(20),
    @Outcome       NVARCHAR(10),
    @Message       NVARCHAR(400) = NULL,
    @NewEventId    BIGINT        OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    -- Application-level guards (CHECK constraints are the real enforcement)
    IF @SourceIp IS NULL OR LEN(LTRIM(RTRIM(@SourceIp))) < 7
        THROW 50001, 'SourceIp is required and must be at least 7 characters.', 1;

    IF @EventType NOT IN ('LOGIN', 'TOKEN_VALIDATION', 'PASSWORD_RESET')
        THROW 50002, 'EventType must be LOGIN, TOKEN_VALIDATION, or PASSWORD_RESET.', 1;

    IF @Outcome NOT IN ('SUCCESS', 'FAIL')
        THROW 50003, 'Outcome must be SUCCESS or FAIL.', 1;

    IF @Message IS NOT NULL AND LEN(@Message) > 400
        THROW 50004, 'Message must not exceed 400 characters.', 1;

    INSERT INTO dbo.AuditEvents
        (OccurredUtc, Username, SourceIp, EventType, Outcome, Message)
    VALUES
        (@OccurredUtc, @Username, @SourceIp, @EventType, @Outcome, @Message);

    SET @NewEventId = SCOPE_IDENTITY();
END;
GO

-- ============================================================
-- 3. Stored procedure — Search (paginated)
-- ============================================================

CREATE OR ALTER PROCEDURE dbo.usp_AuditEvent_Search
(
    @FromUtc            DATETIME2(0)  = NULL,
    @ToUtc              DATETIME2(0)  = NULL,
    @Outcome            NVARCHAR(10)  = NULL,
    @UsernameContains   NVARCHAR(50)  = NULL,
    @SourceIpContains   VARCHAR(45)   = NULL,
    @EventType          NVARCHAR(20)  = NULL,
    @PageNumber         INT           = 1,
    @PageSize           INT           = 25,
    @TotalCount         INT           OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber < 1   SET @PageNumber = 1;
    IF @PageSize   < 1   SET @PageSize   = 25;
    IF @PageSize   > 200 SET @PageSize   = 200;

    DECLARE @Offset INT = (@PageNumber - 1) * @PageSize;

    -- Total matching rows
    SELECT @TotalCount = COUNT_BIG(*)
    FROM   dbo.AuditEvents
    WHERE  (@FromUtc          IS NULL OR OccurredUtc >= @FromUtc)
      AND  (@ToUtc            IS NULL OR OccurredUtc <= @ToUtc)
      AND  (@Outcome          IS NULL OR Outcome      = @Outcome)
      AND  (@EventType        IS NULL OR EventType    = @EventType)
      AND  (@UsernameContains IS NULL OR Username     LIKE N'%' + @UsernameContains + N'%')
      AND  (@SourceIpContains IS NULL OR SourceIp     LIKE  '%' + @SourceIpContains +  '%');

    -- Requested page
    SELECT
        EventId,
        OccurredUtc,
        Username,
        SourceIp,
        EventType,
        Outcome,
        Message,
        CreatedUtc
    FROM  dbo.AuditEvents
    WHERE (@FromUtc          IS NULL OR OccurredUtc >= @FromUtc)
      AND (@ToUtc            IS NULL OR OccurredUtc <= @ToUtc)
      AND (@Outcome          IS NULL OR Outcome      = @Outcome)
      AND (@EventType        IS NULL OR EventType    = @EventType)
      AND (@UsernameContains IS NULL OR Username     LIKE N'%' + @UsernameContains + N'%')
      AND (@SourceIpContains IS NULL OR SourceIp     LIKE  '%' + @SourceIpContains +  '%')
    ORDER BY OccurredUtc DESC, EventId DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

PRINT 'All database objects created successfully.';
GO
