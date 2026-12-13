report 50129 "Reclass FX Diff Round Off"
{
    Caption = 'Reclass FX Difference (Round Off -> FX Gain/Loss)';
    ProcessingOnly = true;
    UsageCategory = Administration;
    ApplicationArea = All;

    // WHAT IT DOES
    //  Creates a balanced 2-line G/L journal in the chosen journal batch:
    //    Debit  "To Account"   (default 576010 Foreign exchange gain / loss)
    //    Credit "From Account" (default 560550 Round Off Clearing)
    //  Default mode only INSERTS the lines. Review them in General Journals, use
    //  Preview Posting, then post from the UI.
    //  "Post Directly" posts the batch immediately (batch must be empty before the run).
    //
    // SAFETY
    //  - Test in a SANDBOX first. Posted entries are hard to reverse.
    //  - Use an EMPTY journal batch (the report refuses to run if the batch has lines).
    //  - Get Finance approval for the amount before posting in production.

    dataset
    {
        dataitem(Dummy; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                Run();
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
                group(Journal)
                {
                    field(TemplateField; TemplateName)
                    {
                        ApplicationArea = All;
                        Caption = 'Journal Template Name';
                        TableRelation = "Gen. Journal Template";
                    }
                    field(BatchField; BatchName)
                    {
                        ApplicationArea = All;
                        Caption = 'Journal Batch Name';
                        trigger OnLookup(var Text: Text): Boolean
                        var
                            GenJnlBatch: Record "Gen. Journal Batch";
                        begin
                            GenJnlBatch.SetRange("Journal Template Name", TemplateName);
                            if Page.RunModal(0, GenJnlBatch) = Action::LookupOK then
                                BatchName := GenJnlBatch.Name;
                        end;
                    }
                }
                group(Posting)
                {
                    field(PostingDateField; PostingDate)
                    {
                        ApplicationArea = All;
                        Caption = 'Posting Date';
                    }
                    field(DocNoField; DocNo)
                    {
                        ApplicationArea = All;
                        Caption = 'Document No.';
                    }
                    field(AmountField; Amount)
                    {
                        ApplicationArea = All;
                        Caption = 'Amount (positive)';
                    }
                    field(ToAccField; ToAccount)
                    {
                        ApplicationArea = All;
                        Caption = 'Debit account (To)';
                        TableRelation = "G/L Account";
                    }
                    field(FromAccField; FromAccount)
                    {
                        ApplicationArea = All;
                        Caption = 'Credit account (From)';
                        TableRelation = "G/L Account";
                    }
                    field(DescField; Description)
                    {
                        ApplicationArea = All;
                        Caption = 'Description';
                    }
                    field(PostDirectlyField; PostDirectly)
                    {
                        ApplicationArea = All;
                        Caption = 'Post Directly (No = only create journal lines)';
                    }
                }
            }
        }

        trigger OnOpenPage()
        begin
            if PostingDate = 0D then
                PostingDate := WorkDate();
            if ToAccount = '' then
                ToAccount := '576010';
            if FromAccount = '' then
                FromAccount := '560550';
            if Description = '' then
                Description := 'Reclass FX diff - re-application PPI-2026-11-0001/0002/0023';
        end;
    }

    var
        TemplateName: Code[10];
        BatchName: Code[10];
        PostingDate: Date;
        DocNo: Code[20];
        Amount: Decimal;
        ToAccount: Code[20];
        FromAccount: Code[20];
        Description: Text[100];
        PostDirectly: Boolean;

    local procedure Run()
    var
        GenJnlLine: Record "Gen. Journal Line";
        GLAccount: Record "G/L Account";
        NextLineNo: Integer;
    begin
        if (TemplateName = '') or (BatchName = '') then
            Error('Select Journal Template Name and Journal Batch Name.');
        if (Amount <= 0) then
            Error('Amount must be greater than zero.');
        if DocNo = '' then
            Error('Enter a Document No.');
        GLAccount.Get(ToAccount);
        GLAccount.Get(FromAccount);

        GenJnlLine.SetRange("Journal Template Name", TemplateName);
        GenJnlLine.SetRange("Journal Batch Name", BatchName);
        if not GenJnlLine.IsEmpty() then
            Error('Journal batch %1 / %2 already has lines. Use an empty batch.', TemplateName, BatchName);

        NextLineNo := 10000;
        InsertLine(NextLineo(NextLineNo), ToAccount, Amount);       // Debit
        InsertLine(NextLineo(NextLineNo), FromAccount, -Amount);    // Credit

        if PostDirectly then begin
            GenJnlLine.Reset();
            GenJnlLine.SetRange("Journal Template Name", TemplateName);
            GenJnlLine.SetRange("Journal Batch Name", BatchName);
            GenJnlLine.FindFirst();
            Codeunit.Run(Codeunit::"Gen. Jnl.-Post Batch", GenJnlLine);
            Message('Posted: Dr %1 / Cr %2, amount %3.', ToAccount, FromAccount, Amount);
        end else
            Message('Journal lines created in %1 / %2. Review and post them from General Journals (use Preview Posting first).', TemplateName, BatchName);
    end;

    local procedure NextLineo(var LineNo: Integer): Integer
    var
        Current: Integer;
    begin
        Current := LineNo;
        LineNo += 10000;
        exit(Current);
    end;

    local procedure InsertLine(LineNo: Integer; AccNo: Code[20]; LineAmount: Decimal)
    var
        GenJnlLine: Record "Gen. Journal Line";
    begin
        GenJnlLine.Init();
        GenJnlLine."Journal Template Name" := TemplateName;
        GenJnlLine."Journal Batch Name" := BatchName;
        GenJnlLine."Line No." := LineNo;
        GenJnlLine.Insert(true);
        GenJnlLine.Validate("Posting Date", PostingDate);
        GenJnlLine.Validate("Document No.", DocNo);
        GenJnlLine.Validate("Account Type", GenJnlLine."Account Type"::"G/L Account");
        GenJnlLine.Validate("Account No.", AccNo);
        // The G/L account's default posting groups get copied onto the line. A plain reclass
        // (Gen. Posting Type = blank) must not carry any posting groups, so clear them.
        GenJnlLine."Gen. Posting Type" := GenJnlLine."Gen. Posting Type"::" ";
        GenJnlLine."Gen. Bus. Posting Group" := '';
        GenJnlLine."Gen. Prod. Posting Group" := '';
        GenJnlLine."VAT Bus. Posting Group" := '';
        GenJnlLine."VAT Prod. Posting Group" := '';
        GenJnlLine.Validate(Description, Description);
        GenJnlLine.Validate(Amount, LineAmount);
        GenJnlLine.Modify(true);
    end;
}
