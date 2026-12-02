namespace Wanamics.WanaVAT;
using Microsoft.Finance.VAT.Ledger;
using Microsoft.Purchases.Payables;
using System.IO;
using Microsoft.Utilities;
using System.Utilities;
Report 87046 "wan Remaining VAT"
{
    ApplicationArea = All;
    Caption = 'Remaining VAT';
    // ProcessingOnly = true;
    UsageCategory = ReportsAndAnalysis;
    DefaultRenderingLayout = WanaVAT;
    dataset
    {
        dataitem(RemainingVAT; "VAT Entry")
        {
            // RequestFilterFields = Type;

            DataItemTableView = sorting("Posting Date", Type, Closed, "VAT Bus. Posting Group", "VAT Prod. Posting Group", Reversed);

            trigger OnPreDataItem()
            begin
                CopyFilters(TempVATEntry);
                SetRange("Posting Date", 0D, PostingDate);
                // SetFilter("Remaining Unrealized Amount", '<>0');
                SetRange(Closed, false);
            end;

            trigger OnAfterGetRecord()
            begin
                if ("Remaining Unrealized Amount" = 0) and ("Remaining Unrealized Base" = 0) then
                    exit;
                TempVATEntry.TransferFields(RemainingVAT, true);
                TempVATEntry.Insert;
            end;
        }
        dataitem(RealizedAfterPostingDate; "VAT Entry")
        {
            DataItemTableView = sorting("Posting Date", Type, Closed, "VAT Bus. Posting Group", "VAT Prod. Posting Group", Reversed);

            trigger OnPreDataItem()
            begin
                CopyFilters(TempVATEntry);
                SetFilter("Posting Date", '>%1', PostingDate);
                // SetFilter("Unrealized VAT Entry No.", '<>0');
                // SetRange(Closed, false);
            end;

            trigger OnAfterGetRecord()
            begin
                if TempVATEntry.Get("Unrealized VAT Entry No.") then begin
                    TempVATEntry."Remaining Unrealized Amount" -= Amount;
                    TempVATEntry."Remaining Unrealized Base" -= Base;
                    if (TempVATEntry."Remaining Unrealized Amount" = 0) and (TempVATEntry."Remaining Unrealized Base" = 0) then
                        TempVATEntry.Delete
                    else
                        TempVATEntry.Modify;
                end else if ("Unrealized VAT Entry No." <> 0) and ((Base <> 0) or (Amount <> 0)) then begin
                    RemainingVAT.Get("Unrealized VAT Entry No.");
                    if RemainingVAT."Posting Date" <= PostingDate then begin
                        TempVATEntry.TransferFields(RemainingVAT, true);
                        TempVATEntry."Remaining Unrealized Amount" := Amount;
                        TempVATEntry."Remaining Unrealized Base" := Base;
                        TempVATEntry.Insert;
                    end;
                end;
            end;
        }
        dataitem("Vendor Ledger Entry"; "Vendor Ledger Entry")
        {
            DataItemTableView = sorting(Open) where(Open = const(true), "Document Type" = filter(<> 'Invoice' & <> 'Credit Memo'));
            trigger OnPreDataItem()
            begin
                if TempVATEntry.GetFilter(Type) = format(TempVATEntry.Type::Sale) then
                    exit;
                if TempVATEntry.GetFilter("Bill-to/Pay-to No.") <> '' then
                    SetFilter("Vendor No.", TempVATEntry.GetFilter("Bill-to/Pay-to No."));
                SetRange("Posting Date", 0D, PostingDate);
                SetFilter("Date Filter", '''''..%1', PostingDate);
                SetAutoCalcFields("Remaining Amt. (LCY)");
            end;

            trigger OnAfterGetRecord()
            begin
                if "Remaining Amt. (LCY)" <> 0 then begin
                    TempVATEntry."Entry No." := -"Entry No."; // Avoid conflict 
                    TempVATEntry.Type := TempVATEntry.Type::Purchase;
                    TempVATEntry."Bill-to/Pay-to No." := "Vendor No.";
                    "Posting Date" := "Posting Date";
                    TempVATEntry."Document Type" := "Document Type";
                    TempVATEntry."Document No." := "Document No.";
                    // TempVATEntry."VAT Bus. Posting Group" := "VAT Bus. Posting Group";
                    // TempVATEntry."VAT Prod. Posting Group" := "VAT Prod. Posting Group";
                    TempVATEntry."Remaining Unrealized Amount" := -"Remaining Amt. (LCY)";
                    TempVATEntry.Insert;
                end;
            end;

        }
        dataitem(TempVATEntry; "VAT Entry")
        {
            UseTemporary = true;
            DataItemTableView = sorting("Posting Date", Type, Closed, "VAT Bus. Posting Group", "VAT Prod. Posting Group", Reversed);
            RequestFilterFields = Type, "Bill-to/Pay-to No.";
            column(Type; TempVATEntry.Type)
            {
                Caption = 'Type';
            }
            column(BilltoPaytoNo; TempVATEntry."Bill-to/Pay-to No.")
            {
                Caption = 'VAT Entry Bill-to/Pay-to No.';
            }
            column(PostingDate; TempVATEntry."Posting Date")
            {
                Caption = 'Posting Date';
            }
            column(DocumentType; TempVATEntry."Document Type")
            {
                Caption = 'Document Type';
            }
            column(DocumentNo; TempVATEntry."Document No.")
            {
                Caption = 'Document No.';
            }
            column(VATBusPostingGroup; TempVATEntry."VAT Bus. Posting Group")
            {
                Caption = 'VAT Bus. Posting Group';
            }
            column(VATProdPostingGroup; TempVATEntry."VAT Prod. Posting Group")
            {
                Caption = 'VAT Prod. Posting Group';
            }
            column(RemainingUnrealizedAmount; TempVATEntry."Remaining Unrealized Amount")
            {
                Caption = 'Remaining Unrealized Amount';
            }
            column(RemainingUnrealizedBase; TempVATEntry."Remaining Unrealized Base")
            {
                Caption = 'Remaining Unrealized Base';
            }

            // trigger OnPreDataItem()
            // begin
            //     // SetRange(Number, 1, TempVATEntry.Count);
            //     // // SetFilter("Remaining Unrealized Amount", '<>0');
            //     // Found := false;
            // end;

            // trigger OnAfterGetRecord()
            // begin
            //     // if not Found then
            //     //     TempVATEntry.FindSet(false)
            //     // else
            //     //     TempVATEntry.Next();
            //     // Found := true;
            // end;
        }
    }

    requestpage
    {
        SaveValues = true;

        layout
        {
            area(content)
            {
                field(PostingDate; PostingDate)
                {
                    ApplicationArea = All;
                    Caption = 'Posting Date';
                }
            }
        }
    }

    rendering
    {
        layout(WanaVAT)
        {
            Type = Excel;
            LayoutFile = './ReportLayouts/wanRemainingVAT.xlsx';
            Caption = 'WanaVAT Remaining VAT (Excel)';
            Summary = 'The WanaVAT Remaining VAT (Excel) provides VAT entries remaining amount analysis.';
        }
    }

    // trigger OnPostReport()
    // begin
    //     Export(TempVATEntry);
    // end;

    var
        // ExcelBuffer: Record "Excel Buffer" temporary;
        // RowNo: Integer;
        // ColumnNo: Integer;
        // SheetName: label 'Data', Locked = true;
        PostingDate: Date;
    // TempVATEntry: Record "VAT Entry" temporary;
    // Found: Boolean;

    // procedure Export(var pRec: Record "VAT Entry")
    // var
    //     ltConfirm: Label 'Do-you want to create an Excel book for %1 %2(s)?';
    //     lProgressDialog: Codeunit "Progress Dialog";
    // begin
    //     lProgressDialog.OpenCopyCountMax('', pRec.Count);
    //     RowNo := 1;
    //     ColumnNo := 1;
    //     ExportTitles(pRec);
    //     if pRec.FindSet then
    //         repeat
    //             lProgressDialog.UpdateCopyCount();
    //             RowNo += 1;
    //             ColumnNo := 1;
    //             ExportToExcelBuffer(pRec);
    //         until pRec.Next = 0;
    //     ExcelBuffer.CreateNewBook(SheetName);
    //     ExcelBuffer.WriteSheet(Format(PostingDate), CompanyName, UserId);
    //     ExcelBuffer.CloseBook;
    //     ExcelBuffer.SetFriendlyFilename(SafeFileName(pRec));
    //     ExcelBuffer.OpenExcel;
    // end;

    // local procedure SafeFileName(var pRec: Record "VAT Entry"): Text
    // var
    //     FileManagement: Codeunit "File Management";
    // begin
    //     exit(FileManagement.GetSafeFileName(CompanyName + ' ' + pRec.FieldCaption(pRec."Remaining Unrealized Amount") + ' ' + Format(PostingDate, 0, 9)));
    // end;

    // local procedure EnterCell(pRowNo: Integer; var pColumnNo: Integer; pCellValue: Text; pBold: Boolean; pUnderLine: Boolean; pNumberFormat: Text; pCellType: Option)
    // begin
    //     ExcelBuffer.Init;
    //     ExcelBuffer.Validate(ExcelBuffer."Row No.", pRowNo);
    //     ExcelBuffer.Validate(ExcelBuffer."Column No.", pColumnNo);
    //     ExcelBuffer."Cell Value as Text" := pCellValue;
    //     ExcelBuffer.Formula := '';
    //     ExcelBuffer.Bold := pBold;
    //     ExcelBuffer.Underline := pUnderLine;
    //     ExcelBuffer.NumberFormat := pNumberFormat;
    //     ExcelBuffer."Cell Type" := pCellType;
    //     ExcelBuffer.Insert;
    //     pColumnNo += 1;
    // end;

    // local procedure ExportTitles(var pRec: Record "VAT Entry")
    // begin
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec.Type), true, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec."Bill-to/Pay-to No."), true, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec."Posting Date"), true, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec."Document Type"), true, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec."Document No."), true, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec."VAT Bus. Posting Group"), true, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec."VAT Prod. Posting Group"), true, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec."Remaining Unrealized Amount"), true, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec.FieldCaption(pRec."Remaining Unrealized Base"), true, false, '', ExcelBuffer."cell type"::Text);
    // end;

    // local procedure ExportToExcelBuffer(var pRec: Record "VAT Entry")
    // begin
    //     EnterCell(RowNo, ColumnNo, Format(pRec.Type), false, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec."Bill-to/Pay-to No.", false, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, Format(pRec."Posting Date"), false, false, '', ExcelBuffer."cell type"::Date);
    //     EnterCell(RowNo, ColumnNo, Format(pRec."Document Type"), false, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec."Document No.", false, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec."VAT Bus. Posting Group", false, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, pRec."VAT Prod. Posting Group", false, false, '', ExcelBuffer."cell type"::Text);
    //     EnterCell(RowNo, ColumnNo, Format(pRec."Remaining Unrealized Amount"), false, false, '', ExcelBuffer."cell type"::Number);
    //     EnterCell(RowNo, ColumnNo, Format(pRec."Remaining Unrealized Base"), false, false, '', ExcelBuffer."cell type"::Number);
    // end;
}
