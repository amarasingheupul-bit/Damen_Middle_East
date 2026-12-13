codeunit 50124 "Desc Change Workflow"
{
    Permissions = tabledata "Posted Line Desc. Change" = rimd;

    var
        WorkflowManagement: Codeunit "Workflow Management";
        WorkflowEventHandling: Codeunit "Workflow Event Handling";
        NoWorkflowErr: Label 'No approval workflow for line description changes is enabled.';
        WorkflowResponseHandling: Codeunit "Workflow Response Handling";

    // ---------- Event codes ----------
    procedure RunWorkflowOnSendCode(): Code[128]
    begin
        exit('RUNWORKFLOWONSENDLINEDESCCHANGE');
    end;

    procedure RunWorkflowOnCancelCode(): Code[128]
    begin
        exit('RUNWORKFLOWONCANCELLINEDESCCHANGE');
    end;

    // ---------- Actions walin call karanne ----------
    procedure SendForApproval(var Change: Record "Posted Line Desc. Change")
    begin
        Change.TestField(Status, Change.Status::Open);
        if not WorkflowManagement.CanExecuteWorkflow(Change, RunWorkflowOnSendCode()) then
            Error(NoWorkflowErr);

        OnSendForApproval(Change);

        // Workflow eka run una passe status eka Pending karanawa
        Change.Get(Change."Entry No.");
        if Change.Status = Change.Status::Open then begin
            Change.Status := Change.Status::"Pending Approval";
            Change.Modify(true);
        end;
    end;

    procedure CancelApproval(var Change: Record "Posted Line Desc. Change")
    begin
        OnCancelApproval(Change);

        Change.Get(Change."Entry No.");
        if Change.Status = Change.Status::"Pending Approval" then begin
            Change.Status := Change.Status::Open;
            Change.Modify(true);
        end;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSendForApproval(var Change: Record "Posted Line Desc. Change")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCancelApproval(var Change: Record "Posted Line Desc. Change")
    begin
    end;

    // ---------- Workflow events register karanna ----------
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Workflow Event Handling", 'OnAddWorkflowEventsToLibrary', '', false, false)]
    local procedure AddEventsToLibrary()
    begin
        WorkflowEventHandling.AddEventToLibrary(RunWorkflowOnSendCode(), Database::"Posted Line Desc. Change",
          'Approval of a posted line description change is requested', 0, false);
        WorkflowEventHandling.AddEventToLibrary(RunWorkflowOnCancelCode(), Database::"Posted Line Desc. Change",
          'Approval of a posted line description change is canceled', 0, false);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Workflow Event Handling", 'OnAddWorkflowEventPredecessorsToLibrary', '', false, false)]
    local procedure AddEventPredecessors(EventFunctionName: Code[128])
    begin
        case EventFunctionName of
            WorkflowEventHandling.RunWorkflowOnApproveApprovalRequestCode(),
            WorkflowEventHandling.RunWorkflowOnRejectApprovalRequestCode(),
            WorkflowEventHandling.RunWorkflowOnDelegateApprovalRequestCode():
                WorkflowEventHandling.AddEventPredecessor(EventFunctionName, RunWorkflowOnSendCode());
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Workflow Response Handling", 'OnAddWorkflowResponsePredecessorsToLibrary', '', false, false)]
    local procedure AddResponsePredecessors(ResponseFunctionName: Code[128])
    begin
        case ResponseFunctionName of
            WorkflowResponseHandling.CreateApprovalRequestsCode():
                WorkflowResponseHandling.AddResponsePredecessor(
                    WorkflowResponseHandling.CreateApprovalRequestsCode(), RunWorkflowOnSendCode());
            WorkflowResponseHandling.SendApprovalRequestForApprovalCode():
                WorkflowResponseHandling.AddResponsePredecessor(
                    WorkflowResponseHandling.SendApprovalRequestForApprovalCode(), RunWorkflowOnSendCode());
            WorkflowResponseHandling.CancelAllApprovalRequestsCode():
                WorkflowResponseHandling.AddResponsePredecessor(
                    WorkflowResponseHandling.CancelAllApprovalRequestsCode(), RunWorkflowOnCancelCode());
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Desc Change Workflow", 'OnSendForApproval', '', false, false)]
    local procedure RunWorkflowOnSend(var Change: Record "Posted Line Desc. Change")
    begin
        WorkflowManagement.HandleEvent(RunWorkflowOnSendCode(), Change);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Desc Change Workflow", 'OnCancelApproval', '', false, false)]
    local procedure RunWorkflowOnCancel(var Change: Record "Posted Line Desc. Change")
    begin
        WorkflowManagement.HandleEvent(RunWorkflowOnCancelCode(), Change);
    end;

    // ---------- Approval Entry eke data ----------
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Approvals Mgmt.", 'OnPopulateApprovalEntryArgument', '', false, false)]
    local procedure PopulateApprovalEntry(var RecRef: RecordRef; var ApprovalEntryArgument: Record "Approval Entry"; WorkflowStepInstance: Record "Workflow Step Instance")
    var
        Change: Record "Posted Line Desc. Change";
    begin
        if RecRef.Number <> Database::"Posted Line Desc. Change" then
            exit;
        RecRef.SetTable(Change);
        ApprovalEntryArgument."Document No." := Change."Document No.";
        ApprovalEntryArgument."Record ID to Approve" := Change.RecordId;
    end;

    // ---------- APPROVE wunama: line eka update karala log eka fill karanawa ----------
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Approvals Mgmt.", 'OnApproveApprovalRequest', '', false, false)]
    local procedure OnApproveRequest(var ApprovalEntry: Record "Approval Entry")
    var
        OtherEntry: Record "Approval Entry";
        Change: Record "Posted Line Desc. Change";
        DescChangeMgt: Codeunit "Desc Change Mgt";
        RecRef: RecordRef;
    begin
        if ApprovalEntry."Table ID" <> Database::"Posted Line Desc. Change" then
            exit;

        // Thawa approver kenek approve karanna thiyenawanam wait karanna
        OtherEntry.SetRange("Table ID", Database::"Posted Line Desc. Change");
        OtherEntry.SetRange("Record ID to Approve", ApprovalEntry."Record ID to Approve");
        OtherEntry.SetFilter(Status, '%1|%2', OtherEntry.Status::Open, OtherEntry.Status::Created);
        if not OtherEntry.IsEmpty() then
            exit;

        if not RecRef.Get(ApprovalEntry."Record ID to Approve") then
            exit;
        RecRef.SetTable(Change);
        if Change.Status <> Change.Status::"Pending Approval" then
            exit;

        DescChangeMgt.ApplyChange(Change);
    end;

    // ---------- REJECT wunama status eka Open karanawa ----------
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Approvals Mgmt.", 'OnRejectApprovalRequest', '', false, false)]
    local procedure OnRejectRequest(var ApprovalEntry: Record "Approval Entry")
    var
        Change: Record "Posted Line Desc. Change";
        RecRef: RecordRef;
    begin
        if ApprovalEntry."Table ID" <> Database::"Posted Line Desc. Change" then
            exit;
        if not RecRef.Get(ApprovalEntry."Record ID to Approve") then
            exit;
        RecRef.SetTable(Change);
        if Change.Status = Change.Status::"Pending Approval" then begin
            Change.Status := Change.Status::Open;
            Change.Modify(true);
        end;
    end;

    // ---------- Approval entry eken record eka open karanna ----------
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Page Management", 'OnConditionalCardPageIDNotFound', '', false, false)]
    local procedure GetPageID(RecordRef: RecordRef; var CardPageID: Integer)
    begin
        if RecordRef.Number = Database::"Posted Line Desc. Change" then
            CardPageID := Page::"Posted Line Desc. Changes";
    end;
}