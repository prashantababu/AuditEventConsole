# Audit Event Console

A lightweight ASP.NET Web Forms application for recording and reviewing
security audit events such as logins, token validations, and password
resets. The project demonstrates a clean separation between the
presentation layer, a single data-access class, and a SQL Server backend
that exposes its operations through stored procedures.

---

> ## ⚠️ **IMPORTANT — Read Before Running**
>
> **Once the solution is downloaded to your local system, do the following three things before running the application:**
>
> **1. Update the SQL connection string** in `AuditEventConsole/Web.config` so that the **Data Source**, **Initial Catalog (DB name)**, and credentials (**User ID / Password**, or **Integrated Security**) match your SQL Server instance:
>
> ```xml
> <add name="AuditEventDb"
>      connectionString="Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=AuditEventDb;Integrated Security=True;TrustServerCertificate=True;Connect Timeout=30;"
>      providerName="System.Data.SqlClient" />
> ```
>
> **2. Set the startup project** — in Solution Explorer, right-click the **`AuditEventConsole`** project and choose **Set as Startup Project**.
>
> **3. Set the start page** — in Solution Explorer, right-click **`AuditConsole.aspx`** and choose **Set as Start Page**.
>
> After completing these three steps, **build the solution and press F5** to run the application.

---

## Features

- **Log a new audit event** — capture the occurrence time (UTC), an
  optional username, the source IP, an event type, an outcome, and an
  optional free-text message.
- **Search and filter** — narrow events by date range, outcome, event
  type, username (contains), or source IP (contains).
- **Paginated results grid** — 25 rows per page, total matching record
  count shown alongside the search controls.
- **Inline detail expander** — long messages are truncated in the grid
  and revealed in full on demand.
- **Server-side validation** — every input is validated before it
  reaches the database, with friendly error messages on the page.
- **Stored-procedure-only data access** — no inline SQL anywhere in the
  application code; all parameters are typed.

---

## Technology Stack

| Layer        | Technology                                    |
|--------------|-----------------------------------------------|
| Framework    | ASP.NET Web Forms on .NET Framework 4.8       |
| Language     | C#                                            |
| Database     | Microsoft SQL Server (2017 or later)          |
| Front-end    | Bootstrap 5, jQuery 3.7                       |
| Hosting      | IIS / IIS Express                             |
| Build / IDE  | Visual Studio 2019 or 2022                    |

---

## Project Structure

```
AuditEventConsole/
├── App_Code/
│   ├── AuditEvent.cs                Domain models + search params/result
│   └── AuditEventRepository.cs      The only class that talks to SQL Server
├── App_Start/
│   ├── BundleConfig.cs              Script/style bundles
│   └── RouteConfig.cs               Friendly URL routes
├── Scripts/site.js                  UTC clock + show-details toggle
├── Styles/site.css                  Page styling
├── AuditConsole.aspx (+ .cs)        Main page — log + search
├── Site.Master (+ .cs)              Shared layout (header, footer, scripts)
├── Default.aspx                     Landing page
├── Error.aspx                       Friendly error page
├── Database.sql                     Schema + stored procedures
├── Web.config                       Connection string + app settings
└── packages.config                  NuGet package list
```

---

## Getting Started

### Prerequisites

- **Visual Studio 2019** or **2022** with the
  *ASP.NET and web development* workload installed.
- **.NET Framework 4.8 Developer Pack**.
- A reachable **SQL Server** instance (Express, Developer, or higher).

### 1. Create the database

Open `AuditEventConsole/Database.sql` in SQL Server Management Studio
(or run it with `sqlcmd`) and execute it against your SQL Server
instance. The script:

- Creates a database named **`AuditEventDb`**
- Creates the **`dbo.AuditEvents`** table with indexes and constraints
- Creates the two stored procedures used by the application

### 2. Configure the connection string

In `AuditEventConsole/Web.config`, update the `AuditEventDb` connection
string to point at your SQL Server:

```xml
<add name="AuditEventDb"
     connectionString="Data Source=.\SQLEXPRESS;Initial Catalog=AuditEventDb;Integrated Security=True;TrustServerCertificate=True;Connect Timeout=30;"
     providerName="System.Data.SqlClient" />
```

Adjust `Data Source` and the authentication settings as needed. For SQL
Authentication, replace `Integrated Security=True` with
`User ID=…;Password=…`.

### 3. Build and run

1. Open `AuditEventConsole.slnx` in Visual Studio.
2. Allow NuGet to restore packages on first build.
3. Press **F5**.

The application launches at:

```
https://localhost:44343/AuditConsole.aspx
```

---

## Database

### Table — `dbo.AuditEvents`

| Column      | Type             | Nullable | Notes                                                           |
|-------------|------------------|----------|-----------------------------------------------------------------|
| EventId     | BIGINT IDENTITY  | No       | Primary key, clustered                                          |
| OccurredUtc | DATETIME2(0)     | No       | When the event actually happened (UTC, second precision)        |
| Username    | NVARCHAR(50)     | Yes      | Optional account name                                           |
| SourceIp    | VARCHAR(45)      | No       | IPv4 (15 chars) or IPv6 (45 chars)                              |
| EventType   | NVARCHAR(20)     | No       | `LOGIN`, `TOKEN_VALIDATION`, or `PASSWORD_RESET`                |
| Outcome     | NVARCHAR(10)     | No       | `SUCCESS` or `FAIL`                                             |
| Message     | NVARCHAR(400)    | Yes      | Optional free-text description                                  |
| CreatedUtc  | DATETIME2(0)     | No       | Row-insert time, auto-populated by `SYSUTCDATETIME()`           |

The table enforces the allowed enum values, the IP length range (7–45),
and the maximum lengths for username and message via `CHECK`
constraints.

### Indexes

| Index                              | Purpose                                                      |
|------------------------------------|--------------------------------------------------------------|
| `IX_AuditEvents_OccurredUtc`       | Default time-sorted listing; covers all displayed columns    |
| `IX_AuditEvents_Outcome_EventType` | Supports filter combinations on Outcome + EventType          |

### Stored Procedures

| Procedure                    | Purpose                                                                                                  |
|------------------------------|----------------------------------------------------------------------------------------------------------|
| `dbo.usp_AuditEvent_Insert`  | Inserts a single audit event. Returns the new `EventId` via an `OUTPUT` parameter.                       |
| `dbo.usp_AuditEvent_Search`  | Returns one page of results plus the total matching row count. Supports six optional filter parameters.  |

`usp_AuditEvent_Search` paginates with `OFFSET … FETCH NEXT` and
computes `@TotalCount` in the same procedure call, so the UI can show a
live record count without a second round-trip.

---

## How the Code Is Organised

- **`AuditEventRepository`** is the single entry point to the database.
  Both pages and helpers use it; no other class constructs a
  `SqlConnection` or a `SqlCommand`. Every parameter is bound through a
  typed `SqlParameter` — there is no string concatenation in any query.
- **`AuditConsole.aspx.cs`** wires up the two sections of the page
  (Log + Search), keeps the active filters in `ViewState` so paging
  stays consistent, and surfaces friendly messages from the repository.
- **Validation** is performed server-side using a combination of
  `RequiredFieldValidator`, `RegularExpressionValidator`, and
  `CustomValidator` controls.
- **Errors** show a generic message on the page while the full
  exception detail is written to `App_Data/audit-errors.log` for
  diagnostics.

---

## Usage Walkthrough

1. The page opens with the **Log New Event** form pre-filled with the
   current UTC time.
2. Fill in the IP, event type, and outcome (and optionally a username /
   message), then click **Save Event**. A success message shows the
   newly assigned `EventId`.
3. Below, the **Search & Review Events** grid lists the most recent
   events. Use the filter controls to narrow the results, then click
   **Search**. The grid paginates 25 rows at a time and shows the total
   matching record count.
4. For events with a long message, click **Show details** to expand it
   inline in the grid.

---

## Author

Submitted by **Prashanta Ganguly** as the first-round assignment for a
.NET interview.
