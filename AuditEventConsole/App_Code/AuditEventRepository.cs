using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Diagnostics;

namespace AuditEventConsole
{
    public class AuditEventRepository
    {
        private static string GetConnectionString()
        {
            return ConfigurationManager.ConnectionStrings["AuditEventDb"].ConnectionString;
        }

        public long InsertEvent(
            DateTime occurredUtc,
            string   username,
            string   sourceIp,
            string   eventType,
            string   outcome,
            string   message)
        {
            try
            {
                using (var conn = new SqlConnection(GetConnectionString()))
                using (var cmd  = new SqlCommand("dbo.usp_AuditEvent_Insert", conn))
                {
                    cmd.CommandType    = CommandType.StoredProcedure;
                    cmd.CommandTimeout = 30;

                    cmd.Parameters.Add("@OccurredUtc", SqlDbType.DateTime2, 0).Value =
                        occurredUtc;

                    cmd.Parameters.Add("@Username", SqlDbType.NVarChar, 50).Value =
                        string.IsNullOrWhiteSpace(username)
                            ? (object)DBNull.Value
                            : username.Trim();

                    cmd.Parameters.Add("@SourceIp", SqlDbType.VarChar, 45).Value =
                        string.IsNullOrEmpty(sourceIp)
                            ? (object)DBNull.Value
                            : sourceIp.Trim();

                    cmd.Parameters.Add("@EventType", SqlDbType.NVarChar, 20).Value =
                        eventType;

                    cmd.Parameters.Add("@Outcome", SqlDbType.NVarChar, 10).Value =
                        outcome;

                    cmd.Parameters.Add("@Message", SqlDbType.NVarChar, 400).Value =
                        string.IsNullOrWhiteSpace(message)
                            ? (object)DBNull.Value
                            : message;

                    var outParam = new SqlParameter("@NewEventId", SqlDbType.BigInt);
                    outParam.Direction = ParameterDirection.Output;
                    cmd.Parameters.Add(outParam);

                    conn.Open();
                    cmd.ExecuteNonQuery();

                    return (long)outParam.Value;
                }
            }
            catch (SqlException ex)
            {
                LogException(ex, "InsertEvent");
                throw new ApplicationException(
                    "Unable to save the audit event. Please try again.", ex);
            }
            catch (Exception ex)
            {
                LogException(ex, "InsertEvent");
                throw new ApplicationException(
                    "An unexpected error occurred while saving the event.", ex);
            }
        }

        public AuditEventSearchResult SearchEvents(AuditEventSearchParams p)
        {
            var result = new AuditEventSearchResult();
            result.Events = new List<AuditEvent>();

            try
            {
                using (var conn = new SqlConnection(GetConnectionString()))
                using (var cmd  = new SqlCommand("dbo.usp_AuditEvent_Search", conn))
                {
                    cmd.CommandType    = CommandType.StoredProcedure;
                    cmd.CommandTimeout = 30;

                    AddNullableDateTime(cmd, "@FromUtc", p.FromUtc);
                    AddNullableDateTime(cmd, "@ToUtc",   p.ToUtc);
                    AddNullableString(cmd, "@Outcome",           SqlDbType.NVarChar, 10,  p.Outcome);
                    AddNullableString(cmd, "@EventType",         SqlDbType.NVarChar, 20,  p.EventType);
                    AddNullableString(cmd, "@UsernameContains",  SqlDbType.NVarChar, 50,  p.UsernameContains);
                    AddNullableString(cmd, "@SourceIpContains",  SqlDbType.VarChar,  45,  p.SourceIpContains);

                    cmd.Parameters.Add("@PageNumber", SqlDbType.Int).Value = p.PageNumber;
                    cmd.Parameters.Add("@PageSize",   SqlDbType.Int).Value = p.PageSize;

                    var totalCountParam = new SqlParameter("@TotalCount", SqlDbType.Int);
                    totalCountParam.Direction = ParameterDirection.Output;
                    cmd.Parameters.Add(totalCountParam);

                    conn.Open();

                    using (var reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            result.Events.Add(MapRow(reader));
                        }
                    }

                    result.TotalCount = totalCountParam.Value == DBNull.Value
                        ? 0
                        : (int)totalCountParam.Value;
                }
            }
            catch (SqlException ex)
            {
                LogException(ex, "SearchEvents");
                throw new ApplicationException(
                    "Unable to retrieve audit events. Please try again.", ex);
            }
            catch (Exception ex)
            {
                LogException(ex, "SearchEvents");
                throw new ApplicationException(
                    "An unexpected error occurred while searching events.", ex);
            }

            return result;
        }

        private static AuditEvent MapRow(SqlDataReader r)
        {
            var e = new AuditEvent();
            e.EventId     = r.GetInt64(r.GetOrdinal("EventId"));
            e.OccurredUtc = r.GetDateTime(r.GetOrdinal("OccurredUtc"));
            e.Username    = r.IsDBNull(r.GetOrdinal("Username"))
                                ? null
                                : r.GetString(r.GetOrdinal("Username"));
            e.SourceIp    = r.GetString(r.GetOrdinal("SourceIp"));
            e.EventType   = r.GetString(r.GetOrdinal("EventType"));
            e.Outcome     = r.GetString(r.GetOrdinal("Outcome"));
            e.Message     = r.IsDBNull(r.GetOrdinal("Message"))
                                ? null
                                : r.GetString(r.GetOrdinal("Message"));
            e.CreatedUtc  = r.GetDateTime(r.GetOrdinal("CreatedUtc"));
            return e;
        }

        private static void AddNullableDateTime(SqlCommand cmd, string name, DateTime? value)
        {
            var p = cmd.Parameters.Add(name, SqlDbType.DateTime2);
            p.Value = value.HasValue ? (object)value.Value : DBNull.Value;
        }

        private static void AddNullableString(
            SqlCommand cmd, string name, SqlDbType type, int size, string value)
        {
            var p = cmd.Parameters.Add(name, type, size);
            p.Value = string.IsNullOrWhiteSpace(value)
                ? (object)DBNull.Value
                : value.Trim();
        }

        internal static void LogException(Exception ex, string context)
        {
            try
            {
                Trace.TraceError("[AuditEventRepository] Error in {0} at {1}: {2}",
                    context, DateTime.UtcNow.ToString("o"), ex.ToString());
            }
            catch { }
        }
    }
}
