report 50127 "Change Posted Invoice Amount"
{
    Caption = 'Change Posted Invoice Amount';
    ProcessingOnly = true;
    UsageCategory = Tasks;
    ApplicationArea = All;
    Permissions = tabledata "Sales Invoice Header" = R,
                  tabledata "Sales Invoice Line" = RM,
                  tabledata "Purch. Inv. Header" = R,
                  tabledata "Purch. Inv. Line" = RM,
                  tabledata "G/L Entry" = RM,
                  tabledata "VAT Entry" = RM,
                  tabledata "Cust. Ledger Entry" = RM,
                  tabledata "Detailed Cust. Ledg. Entry" = RM,
                  tabledata "Vendor Ledger Entry" = RM,
                  tabledata "Detailed Vendor Ledg. Entry" = RM,
                  tabledata "Customer Posting Group" = R,
                  tabledata "Vendor Posting Group" = R,
                  tabledata "VAT Posting Setup" = R;

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Options)
                {
                    field(DocTypeField; DocType)
                    {
                        ApplicationArea = All;
                        Caption = 'Document Type';
                    }
                    field(DocNoField; DocNo)
                    {
                        ApplicationArea = All;
                        Caption = 'Document No.';
                    }
                    field(NewAmountField; NewAmount)
                    {
                        ApplicationArea = All;
                        Caption = 'New Amount (excl. VAT)';
                    }
                }
            }
        }
    }

    trigger OnPreReport()
    begin
        if DocNo = '' then
            Error('Please enter a Document No.');
        // if NewAmount <= 0 then
        //     Error('New Amount must be greater than zero.');
        if not Confirm('This will change posted entries for %1. Continue?', false, DocNo) then
            CurrReport.Quit();

        case DocType of
            DocType::"Sales Invoice":
                ChangeSalesInvoice();
            DocType::"Purchase Invoice":
                ChangePurchInvoice();
        end;
    end;

    // ---------------------------------------------------------------- SALES
    local procedure ChangeSalesInvoice()
    var
        Hdr: Record "Sales Invoice Header";
        Line: Record "Sales Invoice Line";
        CustPostingGroup: Record "Customer Posting Group";
        VATSetup: Record "VAT Posting Setup";
        CustLedgEntry: Record "Cust. Ledger Entry";
        DtldCustLedgEntry: Record "Detailed Cust. Ledg. Entry";
        OldAmount: Decimal;
        OldTotalLCY: Decimal;
        OldVATLCY: Decimal;
        OldBaseLCY: Decimal;
        VATFCY: Decimal;
        NewTotalFCY: Decimal;
        NewTotalLCY: Decimal;
        NewBaseLCY: Decimal;
        NewVATLCY: Decimal;
    begin
        if not Hdr.Get(DocNo) then
            Error('Posted Sales Invoice %1 does not exist.', DocNo);
        if Hdr."Prices Including VAT" then
            Error('Invoices with Prices Including VAT are not supported.');

        Hdr.CalcFields(Amount);
        OldAmount := Hdr.Amount;

        Line.SetRange("Document No.", DocNo);
        Line.SetFilter(Type, '<>%1', Line.Type::" ");
        if Line.Count() <> 1 then
            Error('Invoice %1 has %2 lines. Only single-line invoices are supported.', DocNo, Line.Count());
        Line.FindFirst();
        if Line.Quantity = 0 then
            Error('Quantity on invoice %1 is zero.', DocNo);
        if Line."Inv. Discount Amount" <> 0 then
            Error('Invoices with an invoice discount are not supported.');

        // Customer ledger entry must be untouched (not paid / applied)
        CustLedgEntry.SetRange("Document Type", CustLedgEntry."Document Type"::Invoice);
        CustLedgEntry.SetRange("Document No.", DocNo);
        CustLedgEntry.SetRange("Customer No.", Hdr."Bill-to Customer No.");
        if CustLedgEntry.Count() <> 1 then
            Error('Expected exactly one customer ledger entry for %1.', DocNo);
        CustLedgEntry.FindFirst();

        DtldCustLedgEntry.SetRange("Cust. Ledger Entry No.", CustLedgEntry."Entry No.");
        DtldCustLedgEntry.SetFilter("Entry Type", '<>%1', DtldCustLedgEntry."Entry Type"::"Initial Entry");
        if not DtldCustLedgEntry.IsEmpty() then
            Error('Invoice %1 is already applied or paid. Unapply it first.', DocNo);
        DtldCustLedgEntry.SetRange("Entry Type", DtldCustLedgEntry."Entry Type"::"Initial Entry");
        if DtldCustLedgEntry.Count() <> 1 then
            Error('Expected exactly one initial detailed entry for %1.', DocNo);
        DtldCustLedgEntry.FindFirst();
        OldTotalLCY := Abs(DtldCustLedgEntry."Amount (LCY)");

        OldVATLCY := GetOldVATLCY("General Posting Type"::Sale, Hdr."Posting Date");
        OldBaseLCY := OldTotalLCY - OldVATLCY;

        // New amounts
        if Line."VAT Calculation Type" = Line."VAT Calculation Type"::"Normal VAT" then
            VATFCY := RoundFCY(Hdr."Currency Code", NewAmount * Line."VAT %" / 100)
        else begin
            VATFCY := 0;
            if OldVATLCY <> 0 then
                Error('This VAT calculation type is not supported.');
        end;
        NewTotalFCY := NewAmount + VATFCY;
        NewBaseLCY := ToLCY(Hdr."Currency Code", Hdr."Posting Date", Hdr."Currency Factor", NewAmount);
        NewVATLCY := ToLCY(Hdr."Currency Code", Hdr."Posting Date", Hdr."Currency Factor", VATFCY);
        NewTotalLCY := NewBaseLCY + NewVATLCY;

        // 1. Invoice line
        Line."Unit Price" := Round((NewAmount + Line."Line Discount Amount") / Line.Quantity, 0.00001);
        Line."Line Amount" := NewAmount;
        Line.Amount := NewAmount;
        Line."VAT Base Amount" := NewAmount;
        Line."Amount Including VAT" := NewTotalFCY;
        Line.Modify();

        // 2. G/L entries
        CustPostingGroup.Get(Hdr."Customer Posting Group");
        VATSetup.Get(Line."VAT Bus. Posting Group", Line."VAT Prod. Posting Group");
        UpdateGLEntries(Hdr."Posting Date", CustPostingGroup."Receivables Account", VATSetup."Sales VAT Account",
                        -1, OldTotalLCY, OldBaseLCY, OldVATLCY, NewTotalLCY, NewBaseLCY, NewVATLCY);

        // 3. VAT entry
        UpdateVATEntries("General Posting Type"::Sale, Hdr."Posting Date", -1, NewBaseLCY, NewVATLCY);

        // 4. Customer ledger entry
        CustLedgEntry."Sales (LCY)" := NewBaseLCY;
        CustLedgEntry.Modify();

        // 5. Detailed customer ledger entry
        DtldCustLedgEntry.Amount := NewTotalFCY;
        DtldCustLedgEntry."Amount (LCY)" := NewTotalLCY;
        DtldCustLedgEntry."Debit Amount" := NewTotalFCY;
        DtldCustLedgEntry."Credit Amount" := 0;
        DtldCustLedgEntry."Debit Amount (LCY)" := NewTotalLCY;
        DtldCustLedgEntry."Credit Amount (LCY)" := 0;
        DtldCustLedgEntry.Modify();

        Message('Sales Invoice %1: amount changed from %2 to %3.', DocNo, OldAmount, NewAmount);
    end;

    // ------------------------------------------------------------- PURCHASE
    local procedure ChangePurchInvoice()
    var
        Hdr: Record "Purch. Inv. Header";
        Line: Record "Purch. Inv. Line";
        VendPostingGroup: Record "Vendor Posting Group";
        VATSetup: Record "VAT Posting Setup";
        VendLedgEntry: Record "Vendor Ledger Entry";
        DtldVendLedgEntry: Record "Detailed Vendor Ledg. Entry";
        OldAmount: Decimal;
        OldTotalLCY: Decimal;
        OldVATLCY: Decimal;
        OldBaseLCY: Decimal;
        VATFCY: Decimal;
        NewTotalFCY: Decimal;
        NewTotalLCY: Decimal;
        NewBaseLCY: Decimal;
        NewVATLCY: Decimal;
    begin
        if not Hdr.Get(DocNo) then
            Error('Posted Purchase Invoice %1 does not exist.', DocNo);
        if Hdr."Prices Including VAT" then
            Error('Invoices with Prices Including VAT are not supported.');

        Hdr.CalcFields(Amount);
        OldAmount := Hdr.Amount;

        Line.SetRange("Document No.", DocNo);
        Line.SetFilter(Type, '<>%1', Line.Type::" ");
        if Line.Count() <> 1 then
            Error('Invoice %1 has %2 lines. Only single-line invoices are supported.', DocNo, Line.Count());
        Line.FindFirst();
        if Line.Type <> Line.Type::"G/L Account" then
            Error('Only G/L Account lines are supported on purchase invoices (item cost would be affected).');
        if Line.Quantity = 0 then
            Error('Quantity on invoice %1 is zero.', DocNo);
        if Line."Inv. Discount Amount" <> 0 then
            Error('Invoices with an invoice discount are not supported.');

        VendLedgEntry.SetRange("Document Type", VendLedgEntry."Document Type"::Invoice);
        VendLedgEntry.SetRange("Document No.", DocNo);
        VendLedgEntry.SetRange("Vendor No.", Hdr."Pay-to Vendor No.");
        if VendLedgEntry.Count() <> 1 then
            Error('Expected exactly one vendor ledger entry for %1.', DocNo);
        VendLedgEntry.FindFirst();

        DtldVendLedgEntry.SetRange("Vendor Ledger Entry No.", VendLedgEntry."Entry No.");
        DtldVendLedgEntry.SetFilter("Entry Type", '<>%1', DtldVendLedgEntry."Entry Type"::"Initial Entry");
        if not DtldVendLedgEntry.IsEmpty() then
            Error('Invoice %1 is already applied or paid. Unapply it first.', DocNo);
        DtldVendLedgEntry.SetRange("Entry Type", DtldVendLedgEntry."Entry Type"::"Initial Entry");
        if DtldVendLedgEntry.Count() <> 1 then
            Error('Expected exactly one initial detailed entry for %1.', DocNo);
        DtldVendLedgEntry.FindFirst();
        OldTotalLCY := Abs(DtldVendLedgEntry."Amount (LCY)");

        OldVATLCY := GetOldVATLCY("General Posting Type"::Purchase, Hdr."Posting Date");
        OldBaseLCY := OldTotalLCY - OldVATLCY;

        if Line."VAT Calculation Type" = Line."VAT Calculation Type"::"Normal VAT" then
            VATFCY := RoundFCY(Hdr."Currency Code", NewAmount * Line."VAT %" / 100)
        else begin
            VATFCY := 0;
            if OldVATLCY <> 0 then
                Error('This VAT calculation type is not supported.');
        end;
        NewTotalFCY := NewAmount + VATFCY;
        NewBaseLCY := ToLCY(Hdr."Currency Code", Hdr."Posting Date", Hdr."Currency Factor", NewAmount);
        NewVATLCY := ToLCY(Hdr."Currency Code", Hdr."Posting Date", Hdr."Currency Factor", VATFCY);
        NewTotalLCY := NewBaseLCY + NewVATLCY;

        // 1. Invoice line
        Line."Direct Unit Cost" := Round((NewAmount + Line."Line Discount Amount") / Line.Quantity, 0.00001);
        Line."Line Amount" := NewAmount;
        Line.Amount := NewAmount;
        Line."VAT Base Amount" := NewAmount;
        Line."Amount Including VAT" := NewTotalFCY;
        Line.Modify();

        // 2. G/L entries
        VendPostingGroup.Get(Hdr."Vendor Posting Group");
        VATSetup.Get(Line."VAT Bus. Posting Group", Line."VAT Prod. Posting Group");
        UpdateGLEntries(Hdr."Posting Date", VendPostingGroup."Payables Account", VATSetup."Purchase VAT Account",
                        1, OldTotalLCY, OldBaseLCY, OldVATLCY, NewTotalLCY, NewBaseLCY, NewVATLCY);

        // 3. VAT entry
        UpdateVATEntries("General Posting Type"::Purchase, Hdr."Posting Date", 1, NewBaseLCY, NewVATLCY);

        // 4. Vendor ledger entry
        VendLedgEntry."Purchase (LCY)" := NewBaseLCY;
        VendLedgEntry.Modify();

        // 5. Detailed vendor ledger entry (negative = credit)
        DtldVendLedgEntry.Amount := -NewTotalFCY;
        DtldVendLedgEntry."Amount (LCY)" := -NewTotalLCY;
        DtldVendLedgEntry."Debit Amount" := 0;
        DtldVendLedgEntry."Credit Amount" := NewTotalFCY;
        DtldVendLedgEntry."Debit Amount (LCY)" := 0;
        DtldVendLedgEntry."Credit Amount (LCY)" := NewTotalLCY;
        DtldVendLedgEntry.Modify();

        Message('Purchase Invoice %1: amount changed from %2 to %3.', DocNo, OldAmount, NewAmount);
    end;

    // -------------------------------------------------------------- HELPERS
    // S = -1 for sales (revenue and VAT are credits), +1 for purchase (expense and VAT are debits)
    local procedure UpdateGLEntries(PostingDate: Date; RecPayAcc: Code[20]; VATAcc: Code[20]; S: Integer; OldTotal: Decimal; OldBase: Decimal; OldVAT: Decimal; NewTotal: Decimal; NewBase: Decimal; NewVAT: Decimal)
    var
        GLEntry: Record "G/L Entry";
        RecPayNo: Integer;
        BaseNo: Integer;
        VATNo: Integer;
    begin
        GLEntry.SetRange("Document No.", DocNo);
        GLEntry.SetRange("Posting Date", PostingDate);
        GLEntry.SetRange("Document Type", GLEntry."Document Type"::Invoice);
        if GLEntry.FindSet() then
            repeat
                if (RecPayNo = 0) and (GLEntry."G/L Account No." = RecPayAcc) and (GLEntry.Amount = -S * OldTotal) then
                    RecPayNo := GLEntry."Entry No."
                else
                    if (VATNo = 0) and (OldVAT <> 0) and (GLEntry."G/L Account No." = VATAcc) and (GLEntry.Amount = S * OldVAT) then
                        VATNo := GLEntry."Entry No."
                    else
                        if (BaseNo = 0) and (GLEntry."G/L Account No." <> RecPayAcc) and (GLEntry.Amount = S * OldBase) then
                            BaseNo := GLEntry."Entry No.";
            until GLEntry.Next() = 0;

        if RecPayNo = 0 then
            Error('Could not find the receivables/payables G/L entry for %1.', DocNo);
        if BaseNo = 0 then
            Error('Could not find the sales/purchase G/L entry for %1.', DocNo);
        if (OldVAT <> 0) and (VATNo = 0) then
            Error('Could not find the VAT G/L entry for %1.', DocNo);

        SetGLEntry(RecPayNo, -S * NewTotal, 0, false);
        SetGLEntry(BaseNo, S * NewBase, S * NewVAT, true);
        if VATNo <> 0 then
            SetGLEntry(VATNo, S * NewVAT, 0, false);
    end;

    local procedure SetGLEntry(EntryNo: Integer; NewAmt: Decimal; NewVATAmt: Decimal; SetVATAmount: Boolean)
    var
        GLEntry: Record "G/L Entry";
    begin
        GLEntry.Get(EntryNo);
        GLEntry.Amount := NewAmt;
        if NewAmt > 0 then begin
            GLEntry."Debit Amount" := NewAmt;
            GLEntry."Credit Amount" := 0;
        end else begin
            GLEntry."Debit Amount" := 0;
            GLEntry."Credit Amount" := -NewAmt;
        end;
        if SetVATAmount then
            GLEntry."VAT Amount" := NewVATAmt;
        GLEntry.Modify();
    end;

    local procedure GetOldVATLCY(EntryType: Enum "General Posting Type"; PostingDate: Date): Decimal
    var
        VATEntry: Record "VAT Entry";
    begin
        VATEntry.SetRange(Type, EntryType);
        VATEntry.SetRange("Document No.", DocNo);
        VATEntry.SetRange("Posting Date", PostingDate);
        VATEntry.SetRange("Document Type", VATEntry."Document Type"::Invoice);
        VATEntry.CalcSums(Amount);
        exit(Abs(VATEntry.Amount));
    end;

    local procedure UpdateVATEntries(EntryType: Enum "General Posting Type"; PostingDate: Date; S: Integer; NewBase: Decimal; NewVAT: Decimal)
    var
        VATEntry: Record "VAT Entry";
    begin
        VATEntry.SetRange(Type, EntryType);
        VATEntry.SetRange("Document No.", DocNo);
        VATEntry.SetRange("Posting Date", PostingDate);
        VATEntry.SetRange("Document Type", VATEntry."Document Type"::Invoice);
        if VATEntry.Count() > 1 then
            Error('More than one VAT entry found for %1. Not supported.', DocNo);
        if VATEntry.FindFirst() then begin
            VATEntry.Base := S * NewBase;
            VATEntry.Amount := S * NewVAT;
            VATEntry.Modify();
        end;
    end;

    local procedure RoundFCY(CurrencyCode: Code[10]; Amt: Decimal): Decimal
    var
        Currency: Record Currency;
    begin
        Currency.Initialize(CurrencyCode);
        exit(Round(Amt, Currency."Amount Rounding Precision"));
    end;

    local procedure ToLCY(CurrencyCode: Code[10]; PostingDate: Date; CurrencyFactor: Decimal; Amt: Decimal): Decimal
    var
        CurrExchRate: Record "Currency Exchange Rate";
    begin
        if CurrencyCode = '' then
            exit(Amt);
        exit(CurrExchRate.ExchangeAmtFCYToLCY(PostingDate, CurrencyCode, Amt, CurrencyFactor));
    end;

    var
        DocType: Option "Sales Invoice","Purchase Invoice";
        DocNo: Code[20];
        NewAmount: Decimal;
}