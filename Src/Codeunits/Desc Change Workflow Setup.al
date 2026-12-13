codeunit 50125 "Desc Change Workflow Setup"
{
    Subtype = Install;
    Permissions = tabledata Workflow = rimd;

    trigger OnInstallAppPerCompany()
    begin
        CreateWorkflow(false);
    end;

    procedure CreateWorkflow(ShowMessage: Boolean)
    var
        Workflow: Record Workflow;
        WorkflowSetup: Codeunit "Workflow Setup";
        WorkflowEventHandling: Codeunit "Workflow Event Handling";
        WorkflowResponseHandling: Codeunit "Workflow Response Handling";
        DescChangeWorkflow: Codeunit "Desc Change Workflow";
        ApproverType: Enum "Workflow Approver Type";
        ApproverLimitType: Enum "Workflow Approver Limit Type";
        EmptyDateFormula: DateFormula;
        SendEventID: Integer;
        CreateApprovalID: Integer;
        RejectEventID: Integer;
        CancelEventID: Integer;
    begin
        if Workflow.Get(WorkflowCodeTok) then begin
            if ShowMessage then
                Message(AlreadyExistsMsg);
            exit;
        end;

        WorkflowEventHandling.CreateEventsLibrary();
        WorkflowResponseHandling.CreateResponsesLibrary();

        Workflow.Init();
        Workflow.Code := WorkflowCodeTok;
        Workflow.Description := 'Posted Line Description Change Approval';
        Workflow.Enabled := false;
        Workflow.Insert();

        // 1) Change requested -> create approval request
        SendEventID := WorkflowSetup.InsertEventStep(Workflow,
            DescChangeWorkflow.RunWorkflowOnSendCode(), 0);
        CreateApprovalID := WorkflowSetup.InsertResponseStep(Workflow,
            WorkflowResponseHandling.CreateApprovalRequestsCode(), SendEventID);
        WorkflowSetup.InsertApprovalArgument(CreateApprovalID, ApproverType::Approver,
            ApproverLimitType::"Direct Approver", '', '', EmptyDateFormula, false);

        // 2) Rejected -> reject all requests
        RejectEventID := WorkflowSetup.InsertEventStep(Workflow,
            WorkflowEventHandling.RunWorkflowOnRejectApprovalRequestCode(), CreateApprovalID);
        WorkflowSetup.InsertResponseStep(Workflow,
            WorkflowResponseHandling.RejectAllApprovalRequestsCode(), RejectEventID);

        // 3) Canceled -> cancel all requests
        CancelEventID := WorkflowSetup.InsertEventStep(Workflow,
            DescChangeWorkflow.RunWorkflowOnCancelCode(), CreateApprovalID);
        WorkflowSetup.InsertResponseStep(Workflow,
            WorkflowResponseHandling.CancelAllApprovalRequestsCode(), CancelEventID);
        Workflow.Validate(Enabled, true);
        Workflow.Modify(true);

        if ShowMessage then
            Message(CreatedMsg);
    end;

    var
        WorkflowCodeTok: Label 'LINEDESC', Locked = true;
        CreatedMsg: Label 'Workflow LINEDESC was created and enabled.';
        AlreadyExistsMsg: Label 'Workflow LINEDESC already exists.';
}