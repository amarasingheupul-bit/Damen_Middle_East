pageextension 50146 "ApprovalsActivitiesExt" extends "Approvals Activities"
{
    layout
    {
        addlast("Approvals")
        {
            // field("Desc. Changes to Approve"; Rec."Desc. Changes to Approve")
            // {
            //     ApplicationArea = All;
            //     Caption = 'Desc. Changes to Approve';
            //     ToolTip = 'Posted line description change requests waiting for your approval.';

            //     trigger OnDrillDown()
            //     var
            //         ApprovalEntry: Record "Approval Entry";
            //     begin
            //         ApprovalEntry.SetRange("Table ID", Database::"Posted Line Desc. Change");
            //         ApprovalEntry.SetRange(Status, ApprovalEntry.Status::Open);
            //         ApprovalEntry.SetRange("Approver ID", UserId());
            //         Page.Run(Page::"Approval Entries", ApprovalEntry);
            //     end;
            // }
            field(DescChangesPending; DescChangesPending)
            {
                ApplicationArea = All;
                Caption = 'Desc. Changes to Approve';
                ToolTip = 'Posted line description change requests that are pending approval.';
                Editable = false;

                trigger OnDrillDown()
                var
                    Change: Record "Posted Line Desc. Change";
                begin
                    Change.SetRange(Status, Change.Status::"Pending Approval");
                    Page.Run(Page::"Posted Line Desc. Changes", Change);
                end;
            }
        }
    }



    trigger OnOpenPage()
    begin
        CalcDescChangesPending();
    end;

    local procedure CalcDescChangesPending()
    var
        Change: Record "Posted Line Desc. Change";
    begin
        Change.SetRange(Status, Change.Status::"Pending Approval");
        DescChangesPending := Change.Count();
    end;

    trigger OnAfterGetRecord()
    var
        ApprovalEntry: Record "Approval Entry";
    begin
        CalcDescChangesPending();
        ApprovalEntry.SetRange("Table ID", Database::"Posted Line Desc. Change");
        ApprovalEntry.SetRange(Status, ApprovalEntry.Status::Open);
        ApprovalEntry.SetRange("Approver ID", UserId());
        Rec."Desc. Changes to Approve" := ApprovalEntry.Count();

        ApprovalEntry.Reset();
        ApprovalEntry.SetRange("Table ID", Database::"Posted Line Desc. Change");
        ApprovalEntry.SetFilter(Status, '%1|%2', ApprovalEntry.Status::Open, ApprovalEntry.Status::Created);
        ApprovalEntry.SetRange("Sender ID", UserId());
        Rec."Desc. Changes Sent" := ApprovalEntry.Count();
    end;

    var
        DescChangesPending: Integer;
}