codeunit 50123 "Desc Change Mgt"
{
    Permissions =
        tabledata "Purch. Inv. Line" = rm,
        tabledata "Sales Invoice Line" = rm,
        tabledata "Purch. Inv. Header" = r,
        tabledata "Sales Invoice Header" = r,
        tabledata "Purch. Cr. Memo Line" = rm,
        tabledata "Purch. Cr. Memo Hdr." = r,
        tabledata "Sales Cr.Memo Line" = rm,
        tabledata "Sales Cr.Memo Header" = r,
        tabledata "G/L Entry" = rm,
        tabledata "Vendor Ledger Entry" = rm,
        tabledata "Cust. Ledger Entry" = rm,
        tabledata "Bank Account Ledger Entry" = rm,
        tabledata "Posted Line Desc. Change" = rim;

    procedure RequestChange(DocType: Enum "Posted Line Desc. Doc. Type"; DocNo: Code[20]; LineNo: Integer; NewDescription: Text[100])
    var
        Change: Record "Posted Line Desc. Change";
        DescChangeWorkflow: Codeunit "Desc Change Workflow";
        OldDescription: Text[100];
    begin
        OldDescription := GetCurrentDescription(DocType, DocNo, LineNo);
        if OldDescription = NewDescription then
            Error(SameDescErr);

        Change.SetRange("Document Type", DocType);
        Change.SetRange("Document No.", DocNo);
        Change.SetRange("Line No.", LineNo);
        Change.SetRange(Status, Change.Status::"Pending Approval");
        if not Change.IsEmpty() then
            Error(PendingErr);

        Change.Reset();
        Change.Init();
        Change."Document Type" := DocType;
        Change."Document No." := DocNo;
        Change."Line No." := LineNo;
        Change."Old Description" := OldDescription;
        Change."New Description" := NewDescription;
        Change.Status := Change.Status::Open;
        Change."Requested By" := CopyStr(UserId(), 1, MaxStrLen(Change."Requested By"));
        Change."Requested At" := CurrentDateTime();
        Change.Insert(true);

        DescChangeWorkflow.SendForApproval(Change);
    end;

    procedure ApplyChange(var Change: Record "Posted Line Desc. Change")
    var
        PurchInvLine: Record "Purch. Inv. Line";
        PurchInvHeader: Record "Purch. Inv. Header";
        SalesInvLine: Record "Sales Invoice Line";
        SalesInvHeader: Record "Sales Invoice Header";
        PurchCrMemoLine: Record "Purch. Cr. Memo Line";
        PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr.";
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
        SalesCrMemoHdr: Record "Sales Cr.Memo Header";
        GLEntry: Record "G/L Entry";
        VendLedgEntry: Record "Vendor Ledger Entry";
        CustLedgEntry: Record "Cust. Ledger Entry";
        BankLedgEntry: Record "Bank Account Ledger Entry";
        OldDesc: Text[100];
        PostingDate: Date;
    begin
        OldDesc := GetCurrentDescription(Change."Document Type", Change."Document No.", Change."Line No.");
        Change."Old Description" := OldDesc;

        case Change."Document Type" of
            Change."Document Type"::"Purchase Invoice":
                begin
                    PurchInvHeader.Get(Change."Document No.");
                    PostingDate := PurchInvHeader."Posting Date";

                    PurchInvLine.Get(Change."Document No.", Change."Line No.");
                    PurchInvLine.Description := Change."New Description";
                    PurchInvLine.Modify(false);

                    Change."G/L Entries Updated" :=
                        UpdateGLEntries(Change."Document No.", PostingDate, OldDesc, Change."New Description");
                    Change."Vendor Ledger Entries Updated" :=
                        UpdateVendorLedgerEntries(Change."Document No.", PostingDate, OldDesc, Change."New Description");
                end;
            Change."Document Type"::"Sales Invoice":
                begin
                    SalesInvHeader.Get(Change."Document No.");
                    PostingDate := SalesInvHeader."Posting Date";

                    SalesInvLine.Get(Change."Document No.", Change."Line No.");
                    SalesInvLine.Description := Change."New Description";
                    SalesInvLine.Modify(false);

                    Change."G/L Entries Updated" :=
                        UpdateGLEntries(Change."Document No.", PostingDate, OldDesc, Change."New Description");
                    Change."Cust. Ledger Entries Updated" :=
                        UpdateCustLedgerEntries(Change."Document No.", PostingDate, OldDesc, Change."New Description");
                end;
            Change."Document Type"::"Purchase Credit Memo":
                begin
                    PurchCrMemoHdr.Get(Change."Document No.");
                    PostingDate := PurchCrMemoHdr."Posting Date";

                    PurchCrMemoLine.Get(Change."Document No.", Change."Line No.");
                    PurchCrMemoLine.Description := Change."New Description";
                    PurchCrMemoLine.Modify(false);

                    Change."G/L Entries Updated" :=
                        UpdateGLEntries(Change."Document No.", PostingDate, OldDesc, Change."New Description");
                    Change."Vendor Ledger Entries Updated" :=
                        UpdateVendorLedgerEntries(Change."Document No.", PostingDate, OldDesc, Change."New Description");
                end;
            Change."Document Type"::"Sales Credit Memo":
                begin
                    SalesCrMemoHdr.Get(Change."Document No.");
                    PostingDate := SalesCrMemoHdr."Posting Date";

                    SalesCrMemoLine.Get(Change."Document No.", Change."Line No.");
                    SalesCrMemoLine.Description := Change."New Description";
                    SalesCrMemoLine.Modify(false);

                    Change."G/L Entries Updated" :=
                        UpdateGLEntries(Change."Document No.", PostingDate, OldDesc, Change."New Description");
                    Change."Cust. Ledger Entries Updated" :=
                        UpdateCustLedgerEntries(Change."Document No.", PostingDate, OldDesc, Change."New Description");
                end;
            Change."Document Type"::"G/L Entry":
                begin
                    GLEntry.Get(Change."Line No.");
                    GLEntry.Description := Change."New Description";
                    GLEntry.Modify(false);
                    Change."G/L Entries Updated" := 1;
                end;
            Change."Document Type"::"Vendor Ledger Entry":
                begin
                    VendLedgEntry.Get(Change."Line No.");
                    VendLedgEntry.Description := Change."New Description";
                    VendLedgEntry.Modify(false);
                    Change."Vendor Ledger Entries Updated" := 1;
                end;
            Change."Document Type"::"Customer Ledger Entry":
                begin
                    CustLedgEntry.Get(Change."Line No.");
                    CustLedgEntry.Description := Change."New Description";
                    CustLedgEntry.Modify(false);
                    Change."Cust. Ledger Entries Updated" := 1;
                end;
            Change."Document Type"::"Bank Account Ledger Entry":
                begin
                    BankLedgEntry.Get(Change."Line No.");
                    BankLedgEntry.Description := Change."New Description";
                    BankLedgEntry.Modify(false);
                    Change."Bank Ledger Entries Updated" := 1;
                end;
            else
                Error(UnsupportedTypeErr);
        end;

        Change.Status := Change.Status::Applied;
        Change."Applied By" := CopyStr(UserId(), 1, MaxStrLen(Change."Applied By"));
        Change."Applied At" := CurrentDateTime();
        Change.Modify(true);
    end;

    local procedure UpdateGLEntries(DocNo: Code[20]; PostingDate: Date; OldDesc: Text[100]; NewDesc: Text[100]): Integer
    var
        GLEntry: Record "G/L Entry";
        Counter: Integer;
    begin
        GLEntry.SetRange("Document No.", DocNo);
        GLEntry.SetRange("Posting Date", PostingDate);
        GLEntry.SetRange(Description, OldDesc);
        if GLEntry.FindSet() then
            repeat
                GLEntry.Description := NewDesc;
                GLEntry.Modify(false);
                Counter += 1;
            until GLEntry.Next() = 0;
        exit(Counter);
    end;

    local procedure UpdateVendorLedgerEntries(DocNo: Code[20]; PostingDate: Date; OldDesc: Text[100]; NewDesc: Text[100]): Integer
    var
        VendLedgEntry: Record "Vendor Ledger Entry";
        Counter: Integer;
    begin
        VendLedgEntry.SetRange("Document No.", DocNo);
        VendLedgEntry.SetRange("Posting Date", PostingDate);
        VendLedgEntry.SetRange(Description, OldDesc);
        if VendLedgEntry.FindSet() then
            repeat
                VendLedgEntry.Description := NewDesc;
                VendLedgEntry.Modify(false);
                Counter += 1;
            until VendLedgEntry.Next() = 0;
        exit(Counter);
    end;

    local procedure UpdateCustLedgerEntries(DocNo: Code[20]; PostingDate: Date; OldDesc: Text[100]; NewDesc: Text[100]): Integer
    var
        CustLedgEntry: Record "Cust. Ledger Entry";
        Counter: Integer;
    begin
        CustLedgEntry.SetRange("Document No.", DocNo);
        CustLedgEntry.SetRange("Posting Date", PostingDate);
        CustLedgEntry.SetRange(Description, OldDesc);
        if CustLedgEntry.FindSet() then
            repeat
                CustLedgEntry.Description := NewDesc;
                CustLedgEntry.Modify(false);
                Counter += 1;
            until CustLedgEntry.Next() = 0;
        exit(Counter);
    end;

    local procedure GetCurrentDescription(DocType: Enum "Posted Line Desc. Doc. Type"; DocNo: Code[20]; LineNo: Integer): Text[100]
    var
        PurchInvLine: Record "Purch. Inv. Line";
        SalesInvLine: Record "Sales Invoice Line";
        PurchCrMemoLine: Record "Purch. Cr. Memo Line";
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
        GLEntry: Record "G/L Entry";
        VendLedgEntry: Record "Vendor Ledger Entry";
        CustLedgEntry: Record "Cust. Ledger Entry";
        BankLedgEntry: Record "Bank Account Ledger Entry";
    begin
        case DocType of
            DocType::"Purchase Invoice":
                begin
                    PurchInvLine.Get(DocNo, LineNo);
                    exit(PurchInvLine.Description);
                end;
            DocType::"Sales Invoice":
                begin
                    SalesInvLine.Get(DocNo, LineNo);
                    exit(SalesInvLine.Description);
                end;
            DocType::"Purchase Credit Memo":
                begin
                    PurchCrMemoLine.Get(DocNo, LineNo);
                    exit(PurchCrMemoLine.Description);
                end;
            DocType::"Sales Credit Memo":
                begin
                    SalesCrMemoLine.Get(DocNo, LineNo);
                    exit(SalesCrMemoLine.Description);
                end;
            DocType::"G/L Entry":
                begin
                    GLEntry.Get(LineNo);
                    exit(GLEntry.Description);
                end;
            DocType::"Vendor Ledger Entry":
                begin
                    VendLedgEntry.Get(LineNo);
                    exit(VendLedgEntry.Description);
                end;
            DocType::"Customer Ledger Entry":
                begin
                    CustLedgEntry.Get(LineNo);
                    exit(CustLedgEntry.Description);
                end;
            DocType::"Bank Account Ledger Entry":
                begin
                    BankLedgEntry.Get(LineNo);
                    exit(BankLedgEntry.Description);
                end;
        end;
    end;

    var
        SameDescErr: Label 'The new description is the same as the current description.';
        PendingErr: Label 'There is already a change request pending approval for this line.';
        UnsupportedTypeErr: Label 'This document type is not supported.';
}