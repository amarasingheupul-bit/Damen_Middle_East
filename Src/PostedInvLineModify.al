permissionset 50101 "PostedInvLineModify"
{
    Assignable = true;
    Caption = 'Posted Inv Line Modify';

    Permissions =
        tabledata "Purch. Inv. Line" = RM,
        tabledata "Sales Invoice Line" = RM,
        codeunit "Posted Inv Line Mgt" = X;
}