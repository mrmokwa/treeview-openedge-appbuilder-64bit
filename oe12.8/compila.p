/*------------------------------------------------------------------------
  compila.p - Compila o TreeView do AppBuilder 64-bit.

  Precisa do parametro de sessao -zn (nomes com "_" dos includes do ADE).
  Pelo instalador:  prowin.exe -zn -b -p compila.p -param <pasta>
  Manual:           prowin.exe -zn -p <pasta>\compila.p -param <pasta>

  Gera <pasta>\rcode\adeuib\_tv64.r e _rdwind.r.
  Em modo batch grava o resultado em <pasta>\compila.log.
------------------------------------------------------------------------*/
DEFINE VARIABLE cDir    AS CHARACTER NO-UNDO INITIAL "C:\temp\ab64".
DEFINE VARIABLE cOldPP  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cProgs  AS CHARACTER NO-UNDO INITIAL "adeuib/_tv64.p,adeuib/_rdwind.p".
DEFINE VARIABLE cMsg    AS CHARACTER NO-UNDO.
DEFINE VARIABLE lErro   AS LOGICAL   NO-UNDO.
DEFINE VARIABLE i       AS INTEGER   NO-UNDO.
DEFINE VARIABLE j       AS INTEGER   NO-UNDO.

IF SESSION:PARAMETER <> "" AND SESSION:PARAMETER <> ? THEN
    cDir = RIGHT-TRIM(SESSION:PARAMETER, "~\").

ASSIGN cOldPP  = PROPATH
       PROPATH = cDir + "\src," + PROPATH.

OS-CREATE-DIR VALUE(cDir + "\rcode").
OS-CREATE-DIR VALUE(cDir + "\rcode\adeuib").

DO i = 1 TO NUM-ENTRIES(cProgs):
    COMPILE VALUE(ENTRY(i, cProgs)) SAVE INTO VALUE(cDir + "\rcode") NO-ERROR.
    IF COMPILER:ERROR THEN lErro = TRUE.
    IF COMPILER:ERROR OR ERROR-STATUS:NUM-MESSAGES > 0 THEN DO:
        cMsg = cMsg + ENTRY(i, cProgs) + (IF COMPILER:ERROR THEN ": ERRO" ELSE ": avisos") + "~n".
        DO j = 1 TO ERROR-STATUS:NUM-MESSAGES:
            cMsg = cMsg + "  " + ERROR-STATUS:GET-MESSAGE(j) + "~n".
        END.
    END.
    ELSE
        cMsg = cMsg + ENTRY(i, cProgs) + ": OK~n".
END.

PROPATH = cOldPP.

IF SESSION:BATCH-MODE THEN DO:
    OUTPUT TO VALUE(cDir + "\compila.log").
    PUT UNFORMATTED cMsg (IF lErro THEN "RESULTADO=ERRO" ELSE "RESULTADO=OK") SKIP.
    OUTPUT CLOSE.
    QUIT.
END.

MESSAGE cMsg SKIP(1) "R-code em: " cDir + "\rcode"
    VIEW-AS ALERT-BOX INFORMATION TITLE "TreeView para AppBuilder 64-bit".
