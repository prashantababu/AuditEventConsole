<%@ Page Language="C#" MasterPageFile="~/Site.Master"
         AutoEventWireup="true" CodeBehind="AuditConsole.aspx.cs"
         Inherits="AuditEventConsole.AuditConsole" %>

<asp:Content ID="HeadContent" ContentPlaceHolderID="HeadContent" runat="server">
    <!-- Page-specific styles handled in site.css -->
</asp:Content>

<asp:Content ID="MainContent" ContentPlaceHolderID="MainContent" runat="server">

    <!-- ================================================================
         SECTION 1 — Log New Event
         ================================================================ -->
    <section class="card" id="logSection">
        <h2>Log New Event</h2>

        <asp:ValidationSummary ID="ValidationSummary1" runat="server"
            CssClass="validation-summary" HeaderText="Please fix the following:"
            ValidationGroup="InsertGroup" DisplayMode="BulletList" />

        <asp:Label ID="lblSaveMessage" runat="server" CssClass="save-message" />

        <div class="form-grid">

            <!-- Occurred UTC -->
            <div class="field">
                <asp:Label runat="server" AssociatedControlID="txtOccurredUtc"
                    Text="Occurred UTC *" />
                <asp:TextBox ID="txtOccurredUtc" runat="server"
                    CssClass="form-control" placeholder="yyyy-MM-dd HH:mm:ss" />
                <asp:RequiredFieldValidator runat="server"
                    ControlToValidate="txtOccurredUtc"
                    ValidationGroup="InsertGroup"
                    ErrorMessage="Occurred UTC is required."
                    Display="None" />
                <asp:CustomValidator ID="cvOccurredUtc" runat="server"
                    ControlToValidate="txtOccurredUtc"
                    ValidationGroup="InsertGroup"
                    OnServerValidate="cvOccurredUtc_ServerValidate"
                    ErrorMessage="Occurred UTC is not a valid date/time."
                    Display="None" />
            </div>

            <!-- Username -->
            <div class="field">
                <asp:Label runat="server" AssociatedControlID="txtUsername"
                    Text="Username (optional)" />
                <asp:TextBox ID="txtUsername" runat="server"
                    CssClass="form-control" MaxLength="50" />
                <asp:RegularExpressionValidator runat="server"
                    ControlToValidate="txtUsername"
                    ValidationGroup="InsertGroup"
                    ValidationExpression="^.{0,50}$"
                    ErrorMessage="Username must not exceed 50 characters."
                    Display="None" />
            </div>

            <!-- Source IP -->
            <div class="field">
                <asp:Label runat="server" AssociatedControlID="txtSourceIp"
                    Text="Source IP *" />
                <asp:TextBox ID="txtSourceIp" runat="server"
                    CssClass="form-control" MaxLength="45"
                    placeholder="e.g. 192.168.1.1 or ::1" />
                <asp:RequiredFieldValidator runat="server"
                    ControlToValidate="txtSourceIp"
                    ValidationGroup="InsertGroup"
                    ErrorMessage="Source IP is required."
                    Display="None" />
                <asp:CustomValidator ID="cvSourceIp" runat="server"
                    ControlToValidate="txtSourceIp"
                    ValidationGroup="InsertGroup"
                    OnServerValidate="cvSourceIp_ServerValidate"
                    ErrorMessage="Source IP must be 7 to 45 characters."
                    Display="None" />
            </div>

            <!-- Event Type -->
            <div class="field">
                <asp:Label runat="server" AssociatedControlID="ddlEventType"
                    Text="Event Type *" />
                <asp:DropDownList ID="ddlEventType" runat="server" CssClass="form-control">
                    <asp:ListItem Text="LOGIN"            Value="LOGIN" />
                    <asp:ListItem Text="TOKEN_VALIDATION" Value="TOKEN_VALIDATION" />
                    <asp:ListItem Text="PASSWORD_RESET"   Value="PASSWORD_RESET" />
                </asp:DropDownList>
                <asp:CustomValidator ID="cvEventType" runat="server"
                    ControlToValidate="ddlEventType"
                    ValidationGroup="InsertGroup"
                    OnServerValidate="cvEventType_ServerValidate"
                    ErrorMessage="Event Type must be LOGIN, TOKEN_VALIDATION, or PASSWORD_RESET."
                    Display="None" />
            </div>

            <!-- Outcome -->
            <div class="field">
                <asp:Label runat="server" AssociatedControlID="ddlOutcome"
                    Text="Outcome *" />
                <asp:DropDownList ID="ddlOutcome" runat="server" CssClass="form-control">
                    <asp:ListItem Text="SUCCESS" Value="SUCCESS" />
                    <asp:ListItem Text="FAIL"    Value="FAIL" />
                </asp:DropDownList>
                <asp:CustomValidator ID="cvOutcome" runat="server"
                    ControlToValidate="ddlOutcome"
                    ValidationGroup="InsertGroup"
                    OnServerValidate="cvOutcome_ServerValidate"
                    ErrorMessage="Outcome must be SUCCESS or FAIL."
                    Display="None" />
            </div>

            <!-- Message -->
            <div class="field field--full">
                <asp:Label runat="server" AssociatedControlID="txtMessage"
                    Text="Message (optional, max 400 chars)" />
                <asp:TextBox ID="txtMessage" runat="server"
                    TextMode="MultiLine" Rows="3"
                    CssClass="form-control" MaxLength="400" />
                <asp:RegularExpressionValidator runat="server"
                    ControlToValidate="txtMessage"
                    ValidationGroup="InsertGroup"
                    ValidationExpression="^[\s\S]{0,400}$"
                    ErrorMessage="Message must not exceed 400 characters."
                    Display="None" />
            </div>

        </div><!-- /form-grid -->

        <div class="actions">
            <asp:Button ID="btnSave" runat="server"
                Text="Save Event"
                CssClass="btn btn-primary"
                ValidationGroup="InsertGroup"
                OnClick="btnSave_Click" />
        </div>
    </section>

    <!-- ================================================================
         SECTION 2 — Search & Review
         ================================================================ -->
    <section class="card" id="searchSection">
        <h2>Search &amp; Review Events</h2>

        <!-- Filters -->
        <div class="form-grid filter-grid">

            <div class="field">
                <asp:Label runat="server" AssociatedControlID="txtFromUtc"
                    Text="From UTC" />
                <asp:TextBox ID="txtFromUtc" runat="server"
                    CssClass="form-control" placeholder="yyyy-MM-dd HH:mm:ss" />
            </div>

            <div class="field">
                <asp:Label runat="server" AssociatedControlID="txtToUtc"
                    Text="To UTC" />
                <asp:TextBox ID="txtToUtc" runat="server"
                    CssClass="form-control" placeholder="yyyy-MM-dd HH:mm:ss" />
            </div>

            <div class="field">
                <asp:Label runat="server" AssociatedControlID="ddlFilterOutcome"
                    Text="Outcome" />
                <asp:DropDownList ID="ddlFilterOutcome" runat="server" CssClass="form-control">
                    <asp:ListItem Text="All"     Value="" />
                    <asp:ListItem Text="SUCCESS" Value="SUCCESS" />
                    <asp:ListItem Text="FAIL"    Value="FAIL" />
                </asp:DropDownList>
            </div>

            <div class="field">
                <asp:Label runat="server" AssociatedControlID="ddlFilterEventType"
                    Text="Event Type" />
                <asp:DropDownList ID="ddlFilterEventType" runat="server" CssClass="form-control">
                    <asp:ListItem Text="All"              Value="" />
                    <asp:ListItem Text="LOGIN"            Value="LOGIN" />
                    <asp:ListItem Text="TOKEN_VALIDATION" Value="TOKEN_VALIDATION" />
                    <asp:ListItem Text="PASSWORD_RESET"   Value="PASSWORD_RESET" />
                </asp:DropDownList>
            </div>

            <div class="field">
                <asp:Label runat="server" AssociatedControlID="txtFilterUsername"
                    Text="Username contains" />
                <asp:TextBox ID="txtFilterUsername" runat="server"
                    CssClass="form-control" MaxLength="50" />
            </div>

            <div class="field">
                <asp:Label runat="server" AssociatedControlID="txtFilterSourceIp"
                    Text="Source IP contains" />
                <asp:TextBox ID="txtFilterSourceIp" runat="server"
                    CssClass="form-control" MaxLength="45" />
            </div>

        </div><!-- /filter-grid -->

        <div class="actions search-actions">
            <asp:Button ID="btnSearch" runat="server"
                Text="Search"
                CssClass="btn btn-secondary"
                OnClick="btnSearch_Click"
                CausesValidation="false" />
            <asp:Button ID="btnClear" runat="server"
                Text="Clear Filters"
                CssClass="btn btn-ghost"
                OnClick="btnClear_Click"
                CausesValidation="false" />
            <span class="total-count">
                Total:
                <asp:Label ID="lblTotalCount" runat="server"
                    Text="0" CssClass="count-badge" />
                record(s)
            </span>
        </div>

        <!-- Error banner -->
        <asp:Panel ID="pnlError" runat="server" Visible="false" CssClass="error-panel">
            <asp:Label ID="lblError" runat="server" />
        </asp:Panel>

        <!-- Results grid -->
        <div class="grid-wrapper">
            <asp:GridView ID="gvEvents" runat="server"
                CssClass="data-grid"
                AutoGenerateColumns="false"
                AllowPaging="true"
                PageSize="25"
                OnPageIndexChanging="gvEvents_PageIndexChanging"
                EmptyDataText="No events match the current filters."
                DataKeyNames="EventId">

                <PagerStyle CssClass="grid-pager" />
                <PagerSettings Mode="NumericFirstLast"
                               PageButtonCount="5"
                               FirstPageText="&lt;&lt; First"
                               LastPageText="Last &gt;&gt;" />

                <Columns>

                    <asp:BoundField DataField="OccurredUtc"
                        HeaderText="Occurred UTC"
                        DataFormatString="{0:yyyy-MM-dd HH:mm:ss}"
                        HtmlEncode="true" />

                    <%-- HtmlEncode="true" on BoundField handles automatic encoding --%>
                    <asp:BoundField DataField="Username"
                        HeaderText="Username"
                        HtmlEncode="true"
                        NullDisplayText="&mdash;" />

                    <asp:BoundField DataField="SourceIp"
                        HeaderText="Source IP"
                        HtmlEncode="true" />

                    <asp:BoundField DataField="EventType"
                        HeaderText="Event Type"
                        HtmlEncode="true" />

                    <%-- Outcome: colour-coded via TemplateField with explicit encoding --%>
                    <asp:TemplateField HeaderText="Outcome">
                        <ItemTemplate>
                            <span class='outcome outcome--<%# System.Web.HttpUtility.HtmlEncode(Eval("Outcome")) %>'>
                                <%# System.Web.HttpUtility.HtmlEncode(Eval("Outcome")) %>
                            </span>
                        </ItemTemplate>
                    </asp:TemplateField>

                    <%-- Message: truncated in the grid; full text surfaced via JS toggle --%>
                    <asp:TemplateField HeaderText="Message">
                        <ItemTemplate>
                            <%--
                                data-full-message carries the raw text; jQuery will use .text()
                                to insert it safely — no HTML parsing of user content.
                                HtmlEncode on the attribute value itself is done server-side.
                            --%>
                            <span class="msg-preview">
                                <%# TruncateMessage(Eval("Message") as string) %>
                            </span>
                            <asp:HiddenField ID="hfFullMessage" runat="server"
                                Value='<%# System.Web.HttpUtility.HtmlAttributeEncode(Eval("Message") as string ?? "") %>' />
                            <asp:HyperLink ID="lnkShowDetails" runat="server"
                                NavigateUrl="#"
                                CssClass="show-details-link"
                                Visible='<%# !string.IsNullOrEmpty(Eval("Message") as string) %>'
                                Text="Show details" />
                            <div class="msg-detail" style="display:none;"></div>
                        </ItemTemplate>
                    </asp:TemplateField>

                </Columns>
            </asp:GridView>
        </div>

    </section>

</asp:Content>
