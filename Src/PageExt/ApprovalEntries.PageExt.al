pageextension 50123 "4HC Approval Entries" extends "Approval Entries"
{
    layout
    {
        modify("Document No.")
        {
            Visible = true;
        }
        addafter("Document No.")
        {
            field("Incoming PO"; Rec."Incoming PO")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the incoming PO from the related sales document.';
            }
        }
    }
}