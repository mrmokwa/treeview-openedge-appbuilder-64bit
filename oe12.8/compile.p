/*------------------------------------------------------------------------
  compile.p - Compiles the TreeView for the 64-bit AppBuilder.

  Needs the -zn startup parameter (the ADE includes use "_" names).
  Batch:       prowin.exe -zn -b -p compile.p -param <folder>
  Interactive: prowin.exe -zn -p <folder>\compile.p -param <folder>

  <folder> is the oe<version> folder (it contains src\). Produces
  <folder>\rcode\adeuib\_tv64.r and _rdwind.r. In batch mode the result
  is written to <folder>\compile.log (last line RESULT=OK or RESULT=ERROR).
------------------------------------------------------------------------*/
DEFINE VARIABLE cDir    AS CHARACTER NO-UNDO.
DEFINE VARIABLE cOldPP  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cProgs  AS CHARACTER NO-UNDO INITIAL "adeuib/_tv64.p,adeuib/_rdwind.p".
DEFINE VARIABLE cMsg    AS CHARACTER NO-UNDO.
DEFINE VARIABLE lError  AS LOGICAL   NO-UNDO.
DEFINE VARIABLE i       AS INTEGER   NO-UNDO.
DEFINE VARIABLE j       AS INTEGER   NO-UNDO.

IF SESSION:PARAMETER <> "" AND SESSION:PARAMETER <> ? THEN
    cDir = RIGHT-TRIM(SESSION:PARAMETER, "~\").
ELSE DO:
    /* Default: the folder this program was run from. */
    FILE-INFO:FILE-NAME = THIS-PROCEDURE:FILE-NAME.
    cDir = SUBSTRING(FILE-INFO:FULL-PATHNAME, 1,
                     R-INDEX(FILE-INFO:FULL-PATHNAME, "~\") - 1).
END.

ASSIGN cOldPP  = PROPATH
       PROPATH = cDir + "\src," + PROPATH.

OS-CREATE-DIR VALUE(cDir + "\rcode").
OS-CREATE-DIR VALUE(cDir + "\rcode\adeuib").

DO i = 1 TO NUM-ENTRIES(cProgs):
    COMPILE VALUE(ENTRY(i, cProgs)) SAVE INTO VALUE(cDir + "\rcode") NO-ERROR.
    IF COMPILER:ERROR THEN lError = TRUE.
    IF COMPILER:ERROR OR ERROR-STATUS:NUM-MESSAGES > 0 THEN DO:
        cMsg = cMsg + ENTRY(i, cProgs) + (IF COMPILER:ERROR THEN ": ERROR" ELSE ": warnings") + "~n".
        DO j = 1 TO ERROR-STATUS:NUM-MESSAGES:
            cMsg = cMsg + "  " + ERROR-STATUS:GET-MESSAGE(j) + "~n".
        END.
    END.
    ELSE
        cMsg = cMsg + ENTRY(i, cProgs) + ": OK~n".
END.

PROPATH = cOldPP.

IF SESSION:BATCH-MODE THEN DO:
    OUTPUT TO VALUE(cDir + "\compile.log").
    PUT UNFORMATTED cMsg (IF lError THEN "RESULT=ERROR" ELSE "RESULT=OK") SKIP.
    OUTPUT CLOSE.
    QUIT.
END.

MESSAGE cMsg SKIP(1) "R-code in: " cDir + "\rcode"
    VIEW-AS ALERT-BOX INFORMATION TITLE "TreeView for AppBuilder 64-bit".
