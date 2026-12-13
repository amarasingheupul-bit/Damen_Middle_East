page 50114 "Posted Line Desc. Changes"
{
    Caption = 'Posted Line Description Changes';
    PageType = List;
    SourceTable = "Posted Line Desc. Change";
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    SourceTableView = sorting("Entry No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field("Document Type"; Rec."Document Type") { ApplicationArea = All; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field("Old Description"; Rec."Old Description") { ApplicationArea = All; }
                field("New Description"; Rec."New Description") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Requested By"; Rec."Requested By") { ApplicationArea = All; }
                field("Requested At"; Rec."Requested At") { ApplicationArea = All; }
                field("Applied By"; Rec."Applied By") { ApplicationArea = All; }
                field("Applied At"; Rec."Applied At") { ApplicationArea = All; }
                field("G/L Entries Updated"; Rec."G/L Entries Updated") { ApplicationArea = All; }
                field("Vendor Ledger Entries Updated"; Rec."Vendor Ledger Entries Updated") { ApplicationArea = All; }
                field("Cust. Ledger Entries Updated"; Rec."Cust. Ledger Entries Updated") { ApplicationArea = All; }
                field("Bank Ledger Entries Updated"; Rec."Bank Ledger Entries Updated") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SendApproval)
            {
                ApplicationArea = All;
                Caption = 'Send Approval Request';
                Image = SendApprovalRequest;
                Enabled = Rec.Status = Rec.Status::Open;

                trigger OnAction()
                var
                    DescChangeWorkflow: Codeunit "Desc Change Workflow";
                begin
                    DescChangeWorkflow.SendForApproval(Rec);
                    CurrPage.Update(false);
                end;
            }
            action(CancelApproval)
            {
                ApplicationArea = All;
                Caption = 'Cancel Approval Request';
                Image = CancelApprovalRequest;
                Enabled = Rec.Status = Rec.Status::"Pending Approval";

                trigger OnAction()
                var
                    DescChangeWorkflow: Codeunit "Desc Change Workflow";
                begin
                    DescChangeWorkflow.CancelApproval(Rec);
                    CurrPage.Update(false);
                end;
            }
            // action(Approvals)
            // {
            //     ApplicationArea = All;
            //     Caption = 'Approvals';
            //     Image = Approvals;

            //     trigger OnAction()
            //     var
            //         ApprovalsMgmt: Codeunit "Approvals Mgmt.";
            //     begin
            //         ApprovalsMgmt.OpenApprovalEntriesPage(Rec.RecordId);
            //     end;
            // }
            action(ApplyApproved)
            {
                ApplicationArea = All;
                Caption = 'Approve';
                Image = Apply;
                Enabled = Rec.Status = Rec.Status::"Pending Approval";

                trigger OnAction()
                var
                    ApprovalEntry: Record "Approval Entry";
                    Change: Record "Posted Line Desc. Change";
                    DescChangeMgt: Codeunit "Desc Change Mgt";
                begin
                    ApprovalEntry.SetRange("Table ID", Database::"Posted Line Desc. Change");
                    ApprovalEntry.SetRange("Record ID to Approve", Rec.RecordId);

                    ApprovalEntry.SetFilter(Status, '%1|%2', ApprovalEntry.Status::Open, ApprovalEntry.Status::Created);
                    if not ApprovalEntry.IsEmpty() then
                        Error('This change still has an open approval request.');

                    ApprovalEntry.SetRange(Status, ApprovalEntry.Status::Approved);
                    if ApprovalEntry.IsEmpty() then
                        Error('This change has no approved approval entry.');

                    Change.Get(Rec."Entry No.");
                    DescChangeMgt.ApplyChange(Change);
                    CurrPage.Update(true);
                end;
            }
            action(Approve)
            {
                ApplicationArea = All;
                Caption = 'Approve';
                //Image = Approve;
                Enabled = Rec.Status = Rec.Status::"Pending Approval";

                trigger OnAction()
                var
                    ApprovalsMgmt: Codeunit "Approvals Mgmt.";
                begin
                    ApprovalsMgmt.ApproveRecordApprovalRequest(Rec.RecordId);
                    CurrPage.Update(false);
                end;
            }
            action(Reject)
            {
                ApplicationArea = All;
                Caption = 'Reject';
                Image = Reject;
                Visible = OpenApprovalEntriesExistForCurrUser;

                trigger OnAction()
                var
                    ApprovalsMgmt: Codeunit "Approvals Mgmt.";
                begin
                    ApprovalsMgmt.RejectRecordApprovalRequest(Rec.RecordId);
                    CurrPage.Update(false);
                end;
            }
            action(Delegate)
            {
                ApplicationArea = All;
                Caption = 'Delegate';
                Image = Delegate;
                Visible = OpenApprovalEntriesExistForCurrUser;

                trigger OnAction()
                var
                    ApprovalsMgmt: Codeunit "Approvals Mgmt.";
                begin
                    ApprovalsMgmt.DelegateRecordApprovalRequest(Rec.RecordId);
                    CurrPage.Update(false);
                end;
            }
            action(CreateWorkflow)
            {
                ApplicationArea = All;
                Caption = 'Create Approval Workflow';
                Image = Workflow;
                ToolTip = 'Creates and enables the LINEDESC approval workflow if it does not exist.';

                trigger OnAction()
                var
                    DescChangeWorkflowSetup: Codeunit "Desc Change Workflow Setup";
                begin
                    DescChangeWorkflowSetup.CreateWorkflow(true);
                end;
            }
        }
        area(Promoted)
        {
            actionref(SendApproval_Promoted; SendApproval) { }
            actionref(CancelApproval_Promoted; CancelApproval) { }
            // actionref(Approvals_Promoted; Approvals) { }
            // actionref(Approve_Promoted; Approve) { }
            actionref(Reject_Promoted; Reject) { }
            actionref(Delegate_Promoted; Delegate) { }
            actionref(ApplyApproved_Promoted; ApplyApproved) { }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        ApprovalsMgmt: Codeunit "Approvals Mgmt.";
    begin
        OpenApprovalEntriesExistForCurrUser :=
            ApprovalsMgmt.HasOpenApprovalEntriesForCurrentUser(Rec.RecordId);
    end;

    var
        OpenApprovalEntriesExistForCurrUser: Boolean;
}