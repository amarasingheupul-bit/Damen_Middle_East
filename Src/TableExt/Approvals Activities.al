tableextension 50123 "ApprovalsActivitiesExt" extends "Approvals Activities Cue"
{
    fields
    {
        field(50100; "Desc. Changes to Approve"; Integer)
        {
            Caption = 'Desc. Changes to Approve';
            Editable = false;
        }
        field(50101; "Desc. Changes Sent"; Integer)
        {
            Caption = 'Desc. Changes Sent';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = count("Posted Line Desc. Change" where(Status = const("Pending Approval")));
        }
    }
}