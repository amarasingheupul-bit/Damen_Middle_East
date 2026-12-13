report 50128 "Sync Vend. Entry LCY From GL"
{
    Caption = 'Sync Vendor Entry LCY From G/L';
    ProcessingOnly = true;
    UsageCategory = Administration;
    ApplicationArea = All;
    Permissions = tabledata "Detailed Vendor Ledg. Entry" = RIMD;

    // WHAT IT DOES
    //  For each foreign-currency purchase INVOICE (filtered on the request page) it compares the
    //  vendor ledger LCY amount with what was posted to the vendor's Payables Account in G/L
    //  (same Transaction No.). If they differ AND the invoice has no applications, the
    //  Initial Entry of Detailed Vendor Ledg. Entry is set to the G/L amount.
    //  Invoices with ACTIVE applications (Unapplied = false) are only reported: unapply the
    //  payment first, run this report, then re-apply the payment (this re-posts the
    //  realized gain/loss correctly). Entries that were already unapplied are ignored.
    //
    // SAFETY
    //  - "Apply Changes" is OFF by default = dry run (report only, nothing is modified).
    //  - Always output an Excel list of what was / would be changed.
    //  - TEST IN SANDBOX FIRST. Take a DB backup before running with Apply Changes = Yes.
    //  - Assumes the G/L amount is the correct one. Confirm the EUR rate with Finance first.

    dataset
    {
        dataitem(VLE; "Vendor Ledger Entry")
        {
            DataItemTableView = sorting("Entry No.") where("Document Type" = const(Invoice), "Currency Code" = filter(<> ''));
            RequestFilterFields = "Posting Date", "Document No.", "Vendor No.", "Currency Code";

            trigger OnPreDataItem()
            begin
                InitExcel();
            end;

            trigger OnAfterGetRecord()
            begin
                ProcessEntry();
            end;

            trigger OnPostDataItem()
            begin
                FinishExcel();
            end;
        }
    }

    requestpage
    {
        SaveValues = false;
        layout
        {
            area(Content)
            {
                group(Options)
                {
                    field(ApplyChangesField; ApplyChanges)
                    {
                        ApplicationArea = All;
                        Caption = 'Apply Changes (No = dry run)';
                        ToolTip = 'Leave off to only list the differences. Turn on to update the Initial Entry LCY amount.';
                    }
                    field(IncludeAppliedField; IncludeApplied)
                    {
                        ApplicationArea = All;
                        Caption = 'Include invoices with active applications';
                        ToolTip = 'Updates only the Initial Entry. The application and realized gain/loss entries are NOT changed, so Remaining Amt. (LCY) of the closed invoice will equal the difference afterwards.';
                    }
                }
            }
        }
    }

    var
        TempExcelBuffer: Record "Excel Buffer" temporary;
        ApplyChanges: Boolean;
        IncludeApplied: Boolean;
        RowNo: Integer;
        TotalDiff: Decimal;
        ChangedCount: Integer;
        SkippedCount: Integer;

    local procedure ProcessEntry()
    var
        VendPostingGroup: Record "Vendor Posting Group";
        GLEntry: Record "G/L Entry";
        DtldVLE: Record "Detailed Vendor Ledg. Entry";
        VLELcy: Decimal;
        GLAmount: Decimal;
        Diff: Decimal;
        Status: Text;
        HasActiveApps: Boolean;
    begin
        if not VendPostingGroup.Get(VLE."Vendor Posting Group") then
            exit;

        VLE.CalcFields("Amount (LCY)");
        VLELcy := VLE."Amount (LCY)";

        GLEntry.SetRange("Transaction No.", VLE."Transaction No.");
        GLEntry.SetRange("G/L Account No.", VendPostingGroup."Payables Account");
        GLEntry.SetRange("Document No.", VLE."Document No.");
        GLEntry.SetRange("Posting Date", VLE."Posting Date");
        GLEntry.SetRange("Source Type", GLEntry."Source Type"::Vendor);
        GLEntry.SetRange("Source No.", VLE."Vendor No.");
        GLEntry.CalcSums(Amount);
        GLAmount := GLEntry.Amount;

        Diff := Round(VLELcy - GLAmount, 0.01);
        if Diff = 0 then
            exit;

        // Active applications / realized gain-loss exist -> do not touch automatically.
        // Entries with Unapplied = true (an application that was later unapplied, plus its
        // reversal) cancel each other out, so they are ignored here.
        DtldVLE.SetRange("Vendor Ledger Entry No.", VLE."Entry No.");
        DtldVLE.SetFilter("Entry Type", '<>%1', DtldVLE."Entry Type"::"Initial Entry");
        DtldVLE.SetRange(Unapplied, false);
        HasActiveApps := not DtldVLE.IsEmpty();
        if HasActiveApps and not IncludeApplied then begin
            Status := 'Has active applications - unapply first (or tick Include Applied)';
            SkippedCount += 1;
            AddRow(VLELcy, GLAmount, Diff, Status);
            exit;
        end;

        DtldVLE.Reset();
        DtldVLE.SetRange("Vendor Ledger Entry No.", VLE."Entry No.");
        DtldVLE.SetRange("Entry Type", DtldVLE."Entry Type"::"Initial Entry");
        if not DtldVLE.FindFirst() then begin
            Status := 'Initial entry not found';
            SkippedCount += 1;
            AddRow(VLELcy, GLAmount, Diff, Status);
            exit;
        end;

        if ApplyChanges then begin
            DtldVLE."Amount (LCY)" := GLAmount;
            if GLAmount < 0 then begin
                DtldVLE."Credit Amount (LCY)" := -GLAmount;
                DtldVLE."Debit Amount (LCY)" := 0;
            end else begin
                DtldVLE."Debit Amount (LCY)" := GLAmount;
                DtldVLE."Credit Amount (LCY)" := 0;
            end;
            DtldVLE.Modify(false);
            Status := 'Updated';
            if HasActiveApps then
                Status := 'Updated (initial entry only - applied invoice)';
        end else begin
            Status := 'Would update (dry run)';
            if HasActiveApps then
                Status := 'Would update (applied invoice, initial entry only)';
        end;

        ChangedCount += 1;
        TotalDiff += Diff;
        AddRow(VLELcy, GLAmount, Diff, Status);
    end;

    local procedure InitExcel()
    begin
        TempExcelBuffer.DeleteAll();
        RowNo := 1;
        TotalDiff := 0;
        ChangedCount := 0;
        SkippedCount := 0;
        AddCell(RowNo, 1, 'Document No.', true);
        AddCell(RowNo, 2, 'Vendor No.', true);
        AddCell(RowNo, 3, 'Posting Date', true);
        AddCell(RowNo, 4, 'Currency', true);
        AddCell(RowNo, 5, 'Vendor Ledger LCY', true);
        AddCell(RowNo, 6, 'G/L LCY', true);
        AddCell(RowNo, 7, 'Difference', true);
        AddCell(RowNo, 8, 'Status', true);
    end;

    local procedure AddRow(VLELcy: Decimal; GLAmount: Decimal; Diff: Decimal; Status: Text)
    begin
        RowNo += 1;
        AddCell(RowNo, 1, VLE."Document No.", false);
        AddCell(RowNo, 2, VLE."Vendor No.", false);
        AddCell(RowNo, 3, Format(VLE."Posting Date"), false);
        AddCell(RowNo, 4, VLE."Currency Code", false);
        AddCell(RowNo, 5, Format(VLELcy), false);
        AddCell(RowNo, 6, Format(GLAmount), false);
        AddCell(RowNo, 7, Format(Diff), false);
        AddCell(RowNo, 8, Status, false);
    end;

    local procedure AddCell(Row: Integer; Col: Integer; Value: Text; Bold: Boolean)
    begin
        TempExcelBuffer.Init();
        TempExcelBuffer.Validate("Row No.", Row);
        TempExcelBuffer.Validate("Column No.", Col);
        TempExcelBuffer."Cell Value as Text" := CopyStr(Value, 1, MaxStrLen(TempExcelBuffer."Cell Value as Text"));
        TempExcelBuffer.Bold := Bold;
        TempExcelBuffer.Insert();
    end;

    local procedure FinishExcel()
    begin
        if RowNo > 1 then begin
            TempExcelBuffer.CreateNewBook('Vendor LCY vs GL');
            TempExcelBuffer.WriteSheet('Differences', CompanyName(), UserId());
            TempExcelBuffer.CloseBook();
            TempExcelBuffer.OpenExcel();
        end;
        Message('Entries to change: %1\Skipped (manual): %2\Total difference: %3\Mode: %4',
            ChangedCount, SkippedCount, TotalDiff,
            ApplyChanges ? 'APPLIED' : 'DRY RUN (nothing modified)');
    end;
}
