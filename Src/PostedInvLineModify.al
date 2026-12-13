permissionset 50101 "PostedInvLineModify"
{
    Assignable = true;
    Caption = 'Posted Inv Line Modify';

    Permissions =
        tabledata "Posted Line Desc. Change" = RIMD,
        codeunit "Desc Change Mgt" = X,
        codeunit "Desc Change Workflow" = X,
    page "Posted Line Desc. Changes" = X;
}