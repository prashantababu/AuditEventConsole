using System;
using System.Globalization;
using System.Web.UI;
using System.Web.UI.WebControls;

namespace AuditEventConsole
{
public partial class AuditConsole : Page
{
    private static readonly string[] AllowedEventTypes =
        { "LOGIN", "TOKEN_VALIDATION", "PASSWORD_RESET" };

    private static readonly string[] AllowedOutcomes =
        { "SUCCESS", "FAIL" };

    private readonly AuditEventRepository _repo = new AuditEventRepository();

    // ViewState keys
    private const string VsFromUtc          = "filter_FromUtc";
    private const string VsToUtc            = "filter_ToUtc";
    private const string VsOutcome          = "filter_Outcome";
    private const string VsEventType        = "filter_EventType";
    private const string VsUsernameContains = "filter_UsernameContains";
    private const string VsSourceIpContains = "filter_SourceIpContains";

    protected void Page_Load(object sender, EventArgs e)
    {
        if (!IsPostBack)
        {
            txtOccurredUtc.Text = DateTime.UtcNow.ToString(
                "yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture);

            ExecuteSearch(1);
        }
    }

    // ---- Custom validators ----

    protected void cvOccurredUtc_ServerValidate(object source, ServerValidateEventArgs args)
    {
        DateTime dt;
        args.IsValid = DateTime.TryParse(
            args.Value,
            CultureInfo.InvariantCulture,
            DateTimeStyles.AssumeUniversal | DateTimeStyles.AdjustToUniversal,
            out dt);
    }

    protected void cvSourceIp_ServerValidate(object source, ServerValidateEventArgs args)
    {
        int len = (args.Value ?? "").Trim().Length;
        args.IsValid = len >= 7 && len <= 45;
    }

    protected void cvEventType_ServerValidate(object source, ServerValidateEventArgs args)
    {
        args.IsValid = Array.IndexOf(AllowedEventTypes, args.Value) >= 0;
    }

    protected void cvOutcome_ServerValidate(object source, ServerValidateEventArgs args)
    {
        args.IsValid = Array.IndexOf(AllowedOutcomes, args.Value) >= 0;
    }

    // ---- Insert ----

    protected void btnSave_Click(object sender, EventArgs e)
    {
        if (!Page.IsValid) return;

        try
        {
            DateTime occurredUtc = DateTime.Parse(
                txtOccurredUtc.Text.Trim(),
                CultureInfo.InvariantCulture,
                DateTimeStyles.AssumeUniversal | DateTimeStyles.AdjustToUniversal);

            long newId = _repo.InsertEvent(
                occurredUtc,
                txtUsername.Text,
                txtSourceIp.Text.Trim(),
                ddlEventType.SelectedValue,
                ddlOutcome.SelectedValue,
                txtMessage.Text);

            lblSaveMessage.CssClass = "save-message save-message--success";
            lblSaveMessage.Text     = "Saved — Event ID: " + newId.ToString();

            txtOccurredUtc.Text = DateTime.UtcNow.ToString(
                "yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture);
            txtUsername.Text  = string.Empty;
            txtSourceIp.Text  = string.Empty;
            txtMessage.Text   = string.Empty;
            ddlEventType.SelectedIndex = 0;
            ddlOutcome.SelectedIndex   = 0;

            ExecuteSearch(1);
        }
        catch (ApplicationException ex)
        {
            ShowError(ex.Message);
        }
        catch (Exception ex)
        {
            AuditEventRepository.LogException(ex, "btnSave_Click");
            ShowError("An unexpected error occurred. Please try again.");
        }
    }

    // ---- Search ----

    protected void btnSearch_Click(object sender, EventArgs e)
    {
        SaveFiltersToViewState();
        ExecuteSearch(1);
    }

    protected void btnClear_Click(object sender, EventArgs e)
    {
        txtFromUtc.Text              = string.Empty;
        txtToUtc.Text                = string.Empty;
        ddlFilterOutcome.SelectedIndex   = 0;
        ddlFilterEventType.SelectedIndex = 0;
        txtFilterUsername.Text       = string.Empty;
        txtFilterSourceIp.Text       = string.Empty;

        ClearFiltersFromViewState();
        ExecuteSearch(1);
    }

    protected void gvEvents_PageIndexChanging(object sender, GridViewPageEventArgs e)
    {
        RestoreFiltersFromViewState();
        ExecuteSearch(e.NewPageIndex + 1);
    }

    // ---- Core search ----

    private void ExecuteSearch(int pageNumber)
    {
        pnlError.Visible = false;

        try
        {
            var p = BuildSearchParams(pageNumber);
            var result = _repo.SearchEvents(p);

            gvEvents.PageIndex  = pageNumber - 1;
            gvEvents.DataSource = result.Events;
            gvEvents.DataBind();

            lblTotalCount.Text = result.TotalCount.ToString("N0");
        }
        catch (ApplicationException ex)
        {
            ShowError(ex.Message);
        }
        catch (Exception ex)
        {
            AuditEventRepository.LogException(ex, "ExecuteSearch");
            ShowError("Unable to load events. Please try again.");
        }
    }

    private AuditEventSearchParams BuildSearchParams(int pageNumber)
    {
        var p = new AuditEventSearchParams();
        p.FromUtc          = ParseNullableUtc(txtFromUtc.Text);
        p.ToUtc            = ParseNullableUtc(txtToUtc.Text);
        p.Outcome          = NullIfEmpty(ddlFilterOutcome.SelectedValue);
        p.EventType        = NullIfEmpty(ddlFilterEventType.SelectedValue);
        p.UsernameContains = NullIfEmpty(txtFilterUsername.Text);
        p.SourceIpContains = NullIfEmpty(txtFilterSourceIp.Text);
        p.PageNumber       = pageNumber;
        p.PageSize         = 25;
        return p;
    }

    // ---- ViewState helpers ----

    private void SaveFiltersToViewState()
    {
        ViewState[VsFromUtc]          = txtFromUtc.Text;
        ViewState[VsToUtc]            = txtToUtc.Text;
        ViewState[VsOutcome]          = ddlFilterOutcome.SelectedValue;
        ViewState[VsEventType]        = ddlFilterEventType.SelectedValue;
        ViewState[VsUsernameContains] = txtFilterUsername.Text;
        ViewState[VsSourceIpContains] = txtFilterSourceIp.Text;
    }

    private void RestoreFiltersFromViewState()
    {
        txtFromUtc.Text         = ViewState[VsFromUtc]          as string ?? string.Empty;
        txtToUtc.Text           = ViewState[VsToUtc]            as string ?? string.Empty;
        txtFilterUsername.Text  = ViewState[VsUsernameContains] as string ?? string.Empty;
        txtFilterSourceIp.Text  = ViewState[VsSourceIpContains] as string ?? string.Empty;

        SetDropDown(ddlFilterOutcome,   ViewState[VsOutcome]   as string ?? string.Empty);
        SetDropDown(ddlFilterEventType, ViewState[VsEventType] as string ?? string.Empty);
    }

    private void ClearFiltersFromViewState()
    {
        ViewState.Remove(VsFromUtc);
        ViewState.Remove(VsToUtc);
        ViewState.Remove(VsOutcome);
        ViewState.Remove(VsEventType);
        ViewState.Remove(VsUsernameContains);
        ViewState.Remove(VsSourceIpContains);
    }

    private static void SetDropDown(DropDownList ddl, string value)
    {
        var item = ddl.Items.FindByValue(value);
        if (item != null) ddl.SelectedValue = value;
        else              ddl.SelectedIndex  = 0;
    }

    // ---- Utility ----

    protected string TruncateMessage(string message)
    {
        if (string.IsNullOrEmpty(message))
            return "&mdash;";

        string truncated = message.Length > 80
            ? message.Substring(0, 80) + "..."
            : message;

        return System.Web.HttpUtility.HtmlEncode(truncated);
    }

    private static DateTime? ParseNullableUtc(string text)
    {
        if (string.IsNullOrWhiteSpace(text)) return null;

        DateTime dt;
        if (DateTime.TryParse(text.Trim(),
                CultureInfo.InvariantCulture,
                DateTimeStyles.AssumeUniversal | DateTimeStyles.AdjustToUniversal,
                out dt))
            return dt;

        return null;
    }

    private static string NullIfEmpty(string value)
    {
        return string.IsNullOrWhiteSpace(value) ? null : value.Trim();
    }

    private void ShowError(string message)
    {
        pnlError.Visible = true;
        lblError.Text    = System.Web.HttpUtility.HtmlEncode(message);
    }
}
}
