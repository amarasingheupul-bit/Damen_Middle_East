page 50113 "Audit List"
{
    PageType = List;
    SourceTable = "Audit Trail";
    Caption = 'Audit List';
    ApplicationArea = All;
    UsageCategory = Lists;

    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(content)
        {
            repeater(Group)
            {
                field("Record Source"; Rec."Record Source") { }

                // ---- Sales Order details ----
                field("SO Customer Code"; Rec."SO Customer Code") { }
                field("SO Customer Name"; Rec."SO Customer Name") { }
                field("Sales Order No."; Rec."Sales Order No.") { }
                field("Incoming PO"; Rec."Incoming PO") { }
                field("SO External Document No."; Rec."SO External Document No.") { }
                field("SO Order Date"; Rec."SO Order Date") { }
                field("SO Value"; Rec."SO Value") { }
                field("Sale Type"; Rec."Sale Type") { }
                field("SO Salesperson"; Rec."SO Salesperson") { }
                field("Job No."; Rec."Job No.") { }
                field("Linked PO No."; Rec."Linked PO No.") { }
                field("Linked PO Value"; Rec."Linked PO Value") { }

                // ---- Purchase approval details ----
                field("Document Type"; Rec."Document Type") { }
                field("Document No."; Rec."Document No.") { }
                field("Vendor No."; Rec."Vendor No.") { }
                field("Vendor Name"; Rec."Vendor Name") { }
                field("Purchase Officer"; Rec."Purchase Officer") { }
                field("Sender ID"; Rec."Sender ID") { }
                field("Sent To User"; Rec."Sent To User") { }
                field("Approver 1 Sent DateTime"; Rec."Approver 1 Sent DateTime") { }
                field("Approver Level 1"; Rec."Approver Level 1") { }
                field("Approver 2 Sent DateTime"; Rec."Approver 2 Sent DateTime") { }
                field("Approver Level 2"; Rec."Approver Level 2") { }
                field("Approver1 to Approver2 Duration"; Rec."Approver1 to Approver2 Duration") { }
                field("Sales Secretary"; Rec."Sales Secretary") { }
                field("Area Director"; Rec."Area Director") { }
                field(Amount; Rec.Amount) { }
                field("Currency Code"; Rec."Currency Code") { }
                field("Sent DateTime"; Rec."Sent DateTime") { }
                field("Email Approval Status"; Rec."Email Approval Status") { }
                field("Invoice Status"; Rec."Invoice Status") { }
                field("Status Updated At"; Rec."Status Updated At") { }

                // ---- Posted documents ----
                field("Posted Sales Inv. No."; Rec."Posted Sales Inv. No.") { }
                field("Posted Sales Inv. Status"; Rec."Posted Sales Inv. Status") { }
                field("Posted Purch. Inv. No."; Rec."Posted Purch. Inv. No.") { }
                field("Posted Purch. Inv. Status"; Rec."Posted Purch. Inv. Status") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DeleteAllAuditRecords)
            {
                Caption = 'Delete All Audit Records';
                ToolTip = 'Deletes ALL audit records in the table.';
                Image = Delete;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;

                trigger OnAction()
                var
                    Audit: Record "Audit Trail";
                begin
                    if not Confirm('This will DELETE ALL audit records in the table. Continue?', false) then
                        exit;

                    Audit.Reset();
                    Audit.DeleteAll(false);

                    CurrPage.Update(false);
                    Message('All audit records have been deleted.');
                end;
            }

            // ============================================================
            // Diagnostic: shows what the system can find for the selected row
            // ============================================================
            action(CheckSalesLink)
            {
                Caption = 'Check Sales Link';
                ToolTip = 'Shows which sales data exists for the Job No. of the selected row.';
                Image = Troubleshoot;
                Promoted = true;
                PromotedCategory = Process;

                trigger OnAction()
                var
                    Job: Record Job;
                    SalesLine: Record "Sales Line";
                    SalesInvLine: Record "Sales Invoice Line";
                    PurchLine: Record "Purchase Line";
                    JobFound: Boolean;
                    BillTo: Code[20];
                begin
                    if Rec."Job No." = '' then begin
                        Message('This row has no Job No., so no sales link can be found.');
                        exit;
                    end;

                    JobFound := Job.Get(Rec."Job No.");
                    if JobFound then
                        BillTo := Job."Bill-to Customer No.";

                    SalesLine.SetRange("Document Type", SalesLine."Document Type"::Order);
                    SalesLine.SetRange("Job No.", Rec."Job No.");
                    SalesInvLine.SetRange("Job No.", Rec."Job No.");

                    PurchLine.SetRange("Document Type", Rec."Document Type");
                    PurchLine.SetRange("Document No.", Rec."Document No.");
                    PurchLine.SetFilter("Sales Order No.", '<>%1', '');

                    Message('Job No.: %1\Job card found: %2\Job Bill-to customer: %3\Open sales order lines with this job: %4\Posted sales invoice lines with this job: %5\Purchase lines with Sales Order No.: %6',
                        Rec."Job No.", JobFound, BillTo, SalesLine.Count(), SalesInvLine.Count(), PurchLine.Count());
                end;
            }

            // ============================================================
            // Rebuild: purchase invoices only
            // ============================================================
            action(RebuildAllAuditRecords)
            {
                Caption = 'Update All Audit Records';
                ToolTip = 'Rebuilds audit records for ALL purchase invoices.';
                Image = Refresh;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;

                trigger OnAction()
                var
                    LastAudit: Record "Audit Trail";
                    NextEntryNo: Integer;
                    PurchCount: Integer;
                begin
                    if not Confirm('This will rebuild audit records for ALL purchase invoices. Continue?', false) then
                        exit;

                    LastAudit.Reset();
                    if LastAudit.FindLast() then
                        NextEntryNo := LastAudit."Entry No." + 1
                    else
                        NextEntryNo := 1;

                    BuildPurchaseAudits(NextEntryNo, PurchCount);

                    CurrPage.Update(false);
                    Message('%1 audit records have been created successfully.', PurchCount);
                end;
            }
        }
    }

    // ================================================================
    // Purchase invoices that have approval entries
    // ================================================================
    local procedure BuildPurchaseAudits(var NextEntryNo: Integer; var Counter: Integer)
    var
        PurchHeader: Record "Purchase Header";
        ApprovalEntry: Record "Approval Entry";
        NewAudit: Record "Audit Trail";
    begin
        PurchHeader.Reset();
        PurchHeader.SetRange("Document Type", PurchHeader."Document Type"::Invoice);
        if not PurchHeader.FindSet() then
            exit;

        repeat
            ApprovalEntry.Reset();
            ApprovalEntry.SetRange("Document No.", PurchHeader."No.");
            ApprovalEntry.SetRange("Table ID", Database::"Purchase Header");

            if ApprovalEntry.FindSet() then begin
                NewAudit.Init();
                NewAudit."Entry No." := NextEntryNo;
                NewAudit."Record Source" := NewAudit."Record Source"::Purchase;
                NewAudit."Document Type" := PurchHeader."Document Type";
                NewAudit."Document No." := PurchHeader."No.";
                NewAudit."Vendor No." := PurchHeader."Buy-from Vendor No.";
                NewAudit."Vendor Name" := PurchHeader."Buy-from Vendor Name";
                NewAudit."Purchase Officer" := PurchHeader."Purchaser Code";
                NewAudit."Sender ID" := ApprovalEntry."Sender ID";
                NewAudit."Sent To User" := ApprovalEntry."Approver ID";
                NewAudit."Sent DateTime" := CurrentDateTime;
                NewAudit."Email Approval Status" := PurchHeader."Email Approval Status";
                NewAudit."Invoice Status" := PurchHeader.Status;
                NewAudit."Sales Secretary" := PurchHeader."Sales Secretary Name";
                NewAudit."Area Director" := PurchHeader."Sales/ Area Director Name";
                PurchHeader.CalcFields(Amount);
                NewAudit.Amount := PurchHeader.Amount;
                NewAudit."Currency Code" := PurchHeader."Currency Code";
                NewAudit."Status Updated At" := CurrentDateTime;

                // Approver 1
                NewAudit."Approver Level 1" := ApprovalEntry."Approver ID";
                NewAudit."Approver 1 Sent DateTime" := CurrentDateTime;

                // Approver 2 (if exists)
                if ApprovalEntry.Next() <> 0 then begin
                    NewAudit."Approver Level 2" := ApprovalEntry."Approver ID";
                    NewAudit."Approver 2 Sent DateTime" := CurrentDateTime;
                    NewAudit."Approver1 to Approver2 Duration" :=
                        NewAudit."Approver 2 Sent DateTime" - NewAudit."Approver 1 Sent DateTime";
                end;

                FillSalesOrderDetails(NewAudit, PurchHeader);
                FillPostedDocumentDetails(NewAudit, PurchHeader);

                NewAudit.Insert(false);

                NextEntryNo += 1;
                Counter += 1;
            end;
        until PurchHeader.Next() = 0;
    end;

    // ================================================================
    // Copy the sales header details into the audit record
    // ================================================================
    local procedure CopySalesHeaderDetails(var Audit: Record "Audit Trail"; var SalesHeader: Record "Sales Header")
    begin
        SalesHeader.CalcFields(Amount);

        Audit."Sales Order No." := SalesHeader."No.";
        Audit."SO Customer Code" := SalesHeader."Sell-to Customer No.";
        Audit."SO Customer Name" := SalesHeader."Sell-to Customer Name";
        Audit."SO External Document No." := SalesHeader."External Document No.";
        Audit."SO Order Date" := SalesHeader."Order Date";
        Audit."SO Value" := SalesHeader.Amount;
        Audit."SO Salesperson" := SalesHeader."Salesperson Code";

        // ------------------------------------------------------------
        // TODO - custom fields (not standard BC). Replace with YOUR field names:
        // Audit."Incoming PO" := SalesHeader."<your Incoming PO field>";
        // Audit."Sale Type"   := SalesHeader."<your Sale Type field>";
        // ------------------------------------------------------------
    end;

    // ================================================================
    // For purchase rows: find the linked sales information.
    // Tries, in order:
    //   1) Purchase Line "Sales Order No."
    //   2) Purchase Line "Job No." -> open Sales Order line with same Job No.
    //   3) Purchase Line "Job No." -> Posted Sales Invoice line with same Job No.
    //      (orders are deleted from Sales Header once fully invoiced)
    //   4) Job card Bill-to customer (so customer code / name are never blank)
    // ================================================================
    local procedure FillSalesOrderDetails(var Audit: Record "Audit Trail"; PurchHeader: Record "Purchase Header")
    var
        PurchLine: Record "Purchase Line";
        SalesLine: Record "Sales Line";
        SalesHeader: Record "Sales Header";
        SalesInvLine: Record "Sales Invoice Line";
        SalesInvHeader: Record "Sales Invoice Header";
        Job: Record Job;
        SalesOrderNo: Code[20];
        JobNo: Code[20];
        Found: Boolean;
    begin
        PurchLine.SetRange("Document Type", PurchHeader."Document Type");
        PurchLine.SetRange("Document No.", PurchHeader."No.");

        // 1) Direct link through Sales Order No. on the purchase line
        PurchLine.SetFilter("Sales Order No.", '<>%1', '');
        if PurchLine.FindFirst() then
            SalesOrderNo := PurchLine."Sales Order No.";

        PurchLine.SetRange("Sales Order No.");
        PurchLine.SetFilter("Job No.", '<>%1', '');
        if PurchLine.FindFirst() then
            JobNo := PurchLine."Job No.";

        Audit."Job No." := JobNo;
        Audit."Linked PO No." := PurchHeader."Vendor Invoice No.";
        Audit."Linked PO Value" := Audit.Amount;

        // 2) Open sales order through Job No.
        if (SalesOrderNo = '') and (JobNo <> '') then begin
            SalesLine.SetRange("Document Type", SalesLine."Document Type"::Order);
            SalesLine.SetRange("Job No.", JobNo);
            if SalesLine.FindFirst() then
                SalesOrderNo := SalesLine."Document No.";
        end;

        if SalesOrderNo <> '' then
            if SalesHeader.Get(SalesHeader."Document Type"::Order, SalesOrderNo) then begin
                CopySalesHeaderDetails(Audit, SalesHeader);
                Found := true;
            end;

        // 3) Posted sales invoice (order already fully invoiced)
        if not Found then begin
            if SalesOrderNo <> '' then begin
                SalesInvHeader.SetRange("Order No.", SalesOrderNo);
                Found := SalesInvHeader.FindFirst();
            end;

            if (not Found) and (JobNo <> '') then begin
                SalesInvLine.SetRange("Job No.", JobNo);
                if SalesInvLine.FindFirst() then
                    Found := SalesInvHeader.Get(SalesInvLine."Document No.");
            end;

            if Found then
                CopyPostedSalesInvoiceDetails(Audit, SalesInvHeader);
        end;

        // 4) Last fallback: customer from the Job card
        if (Audit."SO Customer Code" = '') and (JobNo <> '') then
            if Job.Get(JobNo) then begin
                Audit."SO Customer Code" := Job."Bill-to Customer No.";
                Audit."SO Customer Name" := Job."Bill-to Name";
            end;
    end;

    local procedure CopyPostedSalesInvoiceDetails(var Audit: Record "Audit Trail"; var SalesInvHeader: Record "Sales Invoice Header")
    begin
        SalesInvHeader.CalcFields(Amount);

        if SalesInvHeader."Order No." <> '' then
            Audit."Sales Order No." := SalesInvHeader."Order No.";
        Audit."SO Customer Code" := SalesInvHeader."Sell-to Customer No.";
        Audit."SO Customer Name" := SalesInvHeader."Sell-to Customer Name";
        Audit."SO External Document No." := SalesInvHeader."External Document No.";
        Audit."SO Order Date" := SalesInvHeader."Order Date";
        Audit."SO Value" := SalesInvHeader.Amount;
        Audit."SO Salesperson" := SalesInvHeader."Salesperson Code";
        Audit."Posted Sales Inv. No." := SalesInvHeader."No.";
        Audit."Posted Sales Inv. Status" := GetCustInvoiceStatus(SalesInvHeader."No.");

        // TODO custom fields on Sales Invoice Header, if they exist:
        // Audit."Incoming PO" := SalesInvHeader."<your Incoming PO field>";
        // Audit."Sale Type"   := SalesInvHeader."<your Sale Type field>";
    end;

    local procedure FillPostedDocumentDetails(var Audit: Record "Audit Trail"; PurchHeader: Record "Purchase Header")
    var
        SalesInvHeader: Record "Sales Invoice Header";
        PurchInvHeader: Record "Purch. Inv. Header";
    begin
        if Audit."Sales Order No." <> '' then begin
            SalesInvHeader.SetRange("Order No.", Audit."Sales Order No.");
            if SalesInvHeader.FindFirst() then begin
                Audit."Posted Sales Inv. No." := SalesInvHeader."No.";
                Audit."Posted Sales Inv. Status" := GetCustInvoiceStatus(SalesInvHeader."No.");
            end;
        end;

        PurchInvHeader.SetRange("Pre-Assigned No.", PurchHeader."No.");
        if PurchInvHeader.FindFirst() then begin
            Audit."Posted Purch. Inv. No." := PurchInvHeader."No.";
            Audit."Posted Purch. Inv. Status" := GetVendInvoiceStatus(PurchInvHeader."No.");
        end;
    end;

    local procedure GetCustInvoiceStatus(InvoiceNo: Code[20]): Text[20]
    var
        CustLedgEntry: Record "Cust. Ledger Entry";
    begin
        CustLedgEntry.SetRange("Document Type", CustLedgEntry."Document Type"::Invoice);
        CustLedgEntry.SetRange("Document No.", InvoiceNo);
        if not CustLedgEntry.FindFirst() then
            exit('');
        CustLedgEntry.CalcFields("Remaining Amount");
        if CustLedgEntry."Remaining Amount" = 0 then
            exit('Paid');
        exit('Open');
    end;

    local procedure GetVendInvoiceStatus(InvoiceNo: Code[20]): Text[20]
    var
        VendLedgEntry: Record "Vendor Ledger Entry";
    begin
        VendLedgEntry.SetRange("Document Type", VendLedgEntry."Document Type"::Invoice);
        VendLedgEntry.SetRange("Document No.", InvoiceNo);
        if not VendLedgEntry.FindFirst() then
            exit('');
        VendLedgEntry.CalcFields("Remaining Amount");
        if VendLedgEntry."Remaining Amount" = 0 then
            exit('Paid');
        exit('Open');
    end;
}
