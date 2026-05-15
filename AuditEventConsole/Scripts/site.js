/* ================================================================
   Audit Event Console — site.js
   jQuery version: 3.7.x
   ================================================================ */

$(function () {

    /* ------------------------------------------------------------
       UTC clock — updates every second in the footer
       ------------------------------------------------------------ */
    function updateClock() {
        var now = new Date();
        var pad = function (n) { return String(n).padStart(2, '0'); };
        var s = now.getUTCFullYear()  + '-' +
                pad(now.getUTCMonth() + 1) + '-' +
                pad(now.getUTCDate())       + ' ' +
                pad(now.getUTCHours())      + ':' +
                pad(now.getUTCMinutes())    + ':' +
                pad(now.getUTCSeconds());
        $('#utcClock').text(s);
    }
    updateClock();
    setInterval(updateClock, 1000);

    /* ------------------------------------------------------------
       "Show details" toggle — reveals the full message inline.

       Security note: the full message text is read from the hidden
       input's value attribute (set server-side with HtmlAttributeEncode)
       and inserted using jQuery .text(), which treats the string as
       plain text and never parses it as HTML. This prevents any
       HTML/script injection from user-supplied message content.
       ------------------------------------------------------------ */
    $(document).on('click', '.show-details-link', function (e) {
        e.preventDefault();

        var $link   = $(this);
        var $cell   = $link.closest('td');
        var $detail = $cell.find('.msg-detail');

        if ($detail.is(':visible')) {
            // Collapse
            $detail.slideUp(150);
            $link.text('Show details');
        } else {
            // Expand — populate only once
            if ($detail.is(':empty')) {
                // Read from the hidden field (already HTML-attribute-encoded
                // by the server, so .val() gives us the decoded plain text)
                var fullText = $cell.find('input[type=hidden]').val();

                if (fullText && fullText.length > 0) {
                    // .text() inserts as a text node — XSS-safe
                    $detail.text(fullText);
                } else {
                    $detail.text('(no message)');
                }
            }
            $detail.slideDown(150);
            $link.text('Hide details');
        }
    });

    /* ------------------------------------------------------------
       Convenience: set the "Occurred UTC" input to the current
       UTC time whenever the user clicks the label beside it.
       ------------------------------------------------------------ */
    $('label[for="MainContent_txtOccurredUtc"]').css('cursor', 'pointer')
        .attr('title', 'Click to reset to current UTC')
        .on('click', function () {
            var now = new Date();
            var pad = function (n) { return String(n).padStart(2, '0'); };
            var s = now.getUTCFullYear()  + '-' +
                    pad(now.getUTCMonth() + 1) + '-' +
                    pad(now.getUTCDate())       + ' ' +
                    pad(now.getUTCHours())      + ':' +
                    pad(now.getUTCMinutes())    + ':' +
                    pad(now.getUTCSeconds());
            $('#MainContent_txtOccurredUtc').val(s);
        });

});
