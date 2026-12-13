tableextension 50122 "Approval Entry Ext" extends "Approval Entry"
{
    fields
    {
        field(50100; "Incoming PO"; Text[30])
        {
            Caption = 'Incoming PO';
            FieldClass = FlowField;
            CalcFormula = lookup("Sales Header"."Incoming PO"
                where("Document Type" = field("Document Type"),
                      "No." = field("Document No.")));
            Editable = false;
        }
    }
}