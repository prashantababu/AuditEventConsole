using System;
using System.Collections.Generic;

namespace AuditEventConsole
{
    public class AuditEvent
    {
        public long     EventId     { get; set; }
        public DateTime OccurredUtc { get; set; }
        public string   Username    { get; set; }
        public string   SourceIp    { get; set; }
        public string   EventType   { get; set; }
        public string   Outcome     { get; set; }
        public string   Message     { get; set; }
        public DateTime CreatedUtc  { get; set; }
    }

    public class AuditEventSearchParams
    {
        public AuditEventSearchParams()
        {
            PageNumber = 1;
            PageSize   = 25;
        }

        public DateTime? FromUtc          { get; set; }
        public DateTime? ToUtc            { get; set; }
        public string    Outcome          { get; set; }
        public string    UsernameContains { get; set; }
        public string    SourceIpContains { get; set; }
        public string    EventType        { get; set; }
        public int       PageNumber       { get; set; }
        public int       PageSize         { get; set; }
    }

    public class AuditEventSearchResult
    {
        public List<AuditEvent> Events     { get; set; }
        public int              TotalCount { get; set; }
    }
}
