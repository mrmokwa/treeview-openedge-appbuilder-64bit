/*------------------------------------------------------------------------
  File        : adeuib/_tv64.p

  Description : Janela de outline (Procedures / Functions) para arquivos
                code-only (.p / .i) no AppBuilder 64-bit.

                O AppBuilder 32-bit usa o adeuib/_tview.w, que depende do
                TreeView do MSCOMCTL.OCX (só existe em 32-bit). No 64-bit o
                _rdwind.p original nem chama o _tview.w e cria uma janela
                vazia (a "caixa cinza").

                Esta versão não usa OCX nem .NET: é um BROWSE dinâmico ABL
                que imita a árvore (grupos expansíveis). Duplo clique ou
                ENTER numa seção abre o Section Editor nela.

                É executada PERSISTENT pelo adeuib/_rdwind.p ajustado e
                implementa a mesma interface externa do _tview.w (o handle
                fica em _P._tv-proc e o AppBuilder chama createTree,
                addCodeNode, deleteCodeNode, renameCode, setFilename etc.).

  Compilar com os includes do AppBuilder 12.8 (pasta src deste pacote).
------------------------------------------------------------------------*/

{adeuib/uniwidg.i}      /* _U, _C, _P ...                     */
{adeuib/layout.i}       /* _L                                 */
{adeuib/triggers.i}     /* _TRG                               */
{adeuib/sharvars.i}     /* _h_uib, _h_win, _err_recid ...      */

&SCOPED-DEFINE INDENT "      "

DEFINE TEMP-TABLE ttNode NO-UNDO
    FIELD iOrd     AS INTEGER
    FIELD cGroup   AS CHARACTER
    FIELD lHeader  AS LOGICAL
    FIELD cName    AS CHARACTER
    FIELD cDisplay AS CHARACTER FORMAT "x(256)" LABEL "Seções"
    FIELD cSection AS CHARACTER
    FIELD cEvent   AS CHARACTER
    FIELD rTrg     AS RECID
    INDEX ord IS PRIMARY UNIQUE iOrd.

DEFINE VARIABLE gpRecid     AS RECID     NO-UNDO.  /* RECID(_P)            */
DEFINE VARIABLE ghWin       AS HANDLE    NO-UNDO.
DEFINE VARIABLE ghFrame     AS HANDLE    NO-UNDO.
DEFINE VARIABLE ghFltLbl    AS HANDLE    NO-UNDO.
DEFINE VARIABLE ghFilter    AS HANDLE    NO-UNDO.
DEFINE VARIABLE ghBrowse    AS HANDLE    NO-UNDO.
DEFINE VARIABLE ghCol       AS HANDLE    NO-UNDO.
DEFINE VARIABLE ghQuery     AS HANDLE    NO-UNDO.
DEFINE VARIABLE gcFileName  AS CHARACTER NO-UNDO.
DEFINE VARIABLE glProcOpen  AS LOGICAL   NO-UNDO INITIAL TRUE.
DEFINE VARIABLE glFuncOpen  AS LOGICAL   NO-UNDO INITIAL TRUE.
DEFINE VARIABLE glBuilding  AS LOGICAL   NO-UNDO.
/* Ajustes pendentes: o Section Editor avisa ANTES de apagar/renomear */
DEFINE VARIABLE gcSkipSec   AS CHARACTER NO-UNDO.
DEFINE VARIABLE gcSkipEvt   AS CHARACTER NO-UNDO.
DEFINE VARIABLE gcRenOld    AS CHARACTER NO-UNDO.
DEFINE VARIABLE gcRenNew    AS CHARACTER NO-UNDO.
DEFINE VARIABLE gcRenSec    AS CHARACTER NO-UNDO.

ON CLOSE OF THIS-PROCEDURE
    RUN destroyObject.

/* ===================================================================== */
/*  Funções chamadas pelo AppBuilder                                      */
/* ===================================================================== */

FUNCTION getWinHandle RETURNS HANDLE ():
    RETURN ghWin.
END FUNCTION.

FUNCTION setFilename RETURNS CHARACTER (INPUT p_Filename AS CHARACTER):
    gcFileName = p_Filename.
    RUN setColumnLabel.
    RETURN p_Filename.
END FUNCTION.

FUNCTION FileIsHTMLMapping RETURNS LOGICAL ():
    RETURN FALSE.
END FUNCTION.

FUNCTION FileIsPDO RETURNS LOGICAL ():
    RETURN FALSE.
END FUNCTION.

FUNCTION hasFreeFormQuery RETURNS LOGICAL ():
    RETURN FALSE.
END FUNCTION.

FUNCTION getFieldRecids RETURNS CHARACTER ():
    RETURN "".
END FUNCTION.

FUNCTION setUseOCX RETURNS LOGICAL (INPUT pl AS LOGICAL):
    RETURN FALSE.
END FUNCTION.

/* ===================================================================== */
/*  Entradas principais                                                   */
/* ===================================================================== */

PROCEDURE createTree:
    /* Chamado pelo _rdwind.p (cria a janela) e de novo pelo _qssuckr.p
       depois que o arquivo inteiro foi lido (TreeViewUpdate). */
    DEFINE INPUT PARAMETER p_P-RECID AS RECID NO-UNDO.

    gpRecid = p_P-RECID.

    IF NOT VALID-HANDLE(ghWin) THEN
        RUN createWindow.

    /* Na 2a chamada a janela já tem o tamanho final gravado no arquivo. */
    RUN layoutWidgets.
    RUN buildNodes.
END PROCEDURE.

PROCEDURE refreshCurrent:
    RUN buildNodes.
END PROCEDURE.

PROCEDURE addCodeNode:
    DEFINE INPUT PARAMETER p_section AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER p_recid   AS RECID     NO-UNDO.
    DEFINE INPUT PARAMETER p_event   AS CHARACTER NO-UNDO.

    RUN buildNodes.
    RUN selectNode (p_section, p_event).
END PROCEDURE.

PROCEDURE deleteCodeNode:
    /* O Section Editor chama isto ANTES de apagar o _TRG. */
    DEFINE INPUT PARAMETER p_section AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER p_recid   AS RECID     NO-UNDO.
    DEFINE INPUT PARAMETER p_event   AS CHARACTER NO-UNDO.

    ASSIGN gcSkipSec = p_section
           gcSkipEvt = p_event.
    RUN buildNodes.
    ASSIGN gcSkipSec = ""
           gcSkipEvt = "".
END PROCEDURE.

PROCEDURE renameCode:
    /* O Section Editor chama isto ANTES de renomear o _TRG. */
    DEFINE INPUT PARAMETER p_Cur  AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER p_New  AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER p_Type AS CHARACTER NO-UNDO. /* Procedure|Function */

    ASSIGN gcRenOld = p_Cur
           gcRenNew = p_New
           gcRenSec = (IF p_Type BEGINS "Func":U THEN "_FUNCTION":U ELSE "_PROCEDURE":U).
    RUN buildNodes.
    RUN selectNode (gcRenSec, p_New).
    ASSIGN gcRenOld = ""
           gcRenNew = ""
           gcRenSec = "".
END PROCEDURE.

PROCEDURE destroyObject:
    IF VALID-HANDLE(ghBrowse) THEN DELETE WIDGET ghBrowse.
    IF VALID-HANDLE(ghFilter) THEN DELETE WIDGET ghFilter.
    IF VALID-HANDLE(ghFltLbl) THEN DELETE WIDGET ghFltLbl.
    IF VALID-HANDLE(ghFrame)  THEN DELETE WIDGET ghFrame.
    IF VALID-HANDLE(ghQuery)  THEN DELETE OBJECT ghQuery.

    /* A janela normalmente já foi apagada pelo AppBuilder (delete_u.i).
       Só apaga aqui se ela não chegou a ser registrada como janela de design. */
    IF VALID-HANDLE(ghWin) AND NOT CAN-FIND(FIRST _U WHERE _U._HANDLE = ghWin) THEN
        DELETE WIDGET ghWin.

    FIND _P WHERE RECID(_P) = gpRecid NO-ERROR.
    IF AVAILABLE _P AND _P._tv-proc = THIS-PROCEDURE THEN
        _P._tv-proc = ?.

    DELETE PROCEDURE THIS-PROCEDURE.
END PROCEDURE.

/* Entradas usadas só por arquivos Web/SDO no _tview.w original.
   Ficam vazias para que nenhuma chamada do AppBuilder dê erro. */
PROCEDURE deleteObject:
    DEFINE INPUT PARAMETER p_URecid AS RECID NO-UNDO.
END PROCEDURE.

PROCEDURE chooseDataObject:
END PROCEDURE.

PROCEDURE doChooseDataSource:
END PROCEDURE.

PROCEDURE setDataObject:
    DEFINE INPUT PARAMETER pcNewSDO AS CHARACTER NO-UNDO.
END PROCEDURE.

PROCEDURE chooseSDO:
    DEFINE INPUT PARAMETER pcAction      AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER plIsFocusHere AS LOGICAL   NO-UNDO.
END PROCEDURE.

PROCEDURE ab_dataSourceRemoved:
    DEFINE INPUT PARAMETER prID     AS RECID     NO-UNDO.
    DEFINE INPUT PARAMETER pcTables AS CHARACTER NO-UNDO.
END PROCEDURE.

PROCEDURE AutoMapAll:
END PROCEDURE.

PROCEDURE UnMapAll:
    DEFINE INPUT PARAMETER pTables AS CHARACTER NO-UNDO.
END PROCEDURE.

PROCEDURE doFieldMap:
    DEFINE INPUT PARAMETER uhandle AS HANDLE NO-UNDO.
END PROCEDURE.

PROCEDURE doUnmapField:
    DEFINE INPUT PARAMETER uhandle AS HANDLE NO-UNDO.
END PROCEDURE.

PROCEDURE doChooseQuery:
    DEFINE INPUT PARAMETER uhandle AS HANDLE NO-UNDO.
END PROCEDURE.

PROCEDURE refreshFields:
END PROCEDURE.

PROCEDURE createSONode:
    DEFINE INPUT PARAMETER pr_uRecid AS RECID NO-UNDO.
END PROCEDURE.

PROCEDURE updateTVNode:
    DEFINE INPUT PARAMETER p_Recid AS RECID NO-UNDO.
END PROCEDURE.

PROCEDURE removeNode:
    DEFINE INPUT PARAMETER p_Recid AS RECID NO-UNDO.
END PROCEDURE.

PROCEDURE winResize:
    DEFINE INPUT PARAMETER p_hWindow AS HANDLE NO-UNDO.
    RUN layoutWidgets.
END PROCEDURE.

PROCEDURE exportWidgets:
    DEFINE INPUT PARAMETER pcPath AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER pcFile AS CHARACTER NO-UNDO.
END PROCEDURE.

/* ===================================================================== */
/*  Janela                                                                */
/* ===================================================================== */

PROCEDURE createWindow PRIVATE:
    /* Mesmos atributos que o _rdwind.p usa na janela simples de design. */
    FIND _P WHERE RECID(_P) = gpRecid.
    FIND _U WHERE RECID(_U) = _P._u-recid.
    FIND _L WHERE RECID(_L) = _U._lo-recid.
    FIND _C WHERE RECID(_C) = _U._x-recid.

    CREATE WINDOW ghWin
        ASSIGN PARENT             = _h_menu_win
               BGCOLOR            = IF _L._WIN-TYPE THEN _L._BGCOLOR ELSE _tty_bgcolor
               FGCOLOR            = IF _L._WIN-TYPE THEN _L._FGCOLOR ELSE _tty_fgcolor
               FONT               = IF _L._WIN-TYPE THEN _L._FONT    ELSE _tty_font
               MESSAGE-AREA       = _C._MESSAGE-AREA
               SCROLL-BARS        = FALSE
               STATUS-AREA-FONT   = _C._STATUS-AREA-FONT
               STATUS-AREA        = _C._STATUS-AREA
               THREE-D            = TRUE
               MIN-BUTTON         = TRUE
               MAX-BUTTON         = TRUE
               RESIZE             = TRUE
               SHOW-IN-TASKBAR    = FALSE
               KEEP-FRAME-Z-ORDER = TRUE
               WIDTH              = 50
               HEIGHT             = 16
               TITLE              = _U._LABEL
        TRIGGERS:
            /* Iguais ao adeuib/windtrig.i, exceto WINDOW-RESIZED, que
               também precisa redimensionar o browse. */
            ON ENTRY             PERSISTENT RUN wind-event IN _h_uib ("WINDOW-ENTRY":U).
            ON MOUSE-SELECT-DOWN PERSISTENT RUN wind-select-down IN _h_uib.
            ON MOUSE-SELECT-UP   PERSISTENT RUN wind-select-up   IN _h_uib.
            ON WINDOW-CLOSE      PERSISTENT RUN wind-event IN _h_uib ("WINDOW-CLOSE":U).
            ON WINDOW-MINIMIZED  PERSISTENT RUN wind-event IN _h_uib ("WINDOW-MINIMIZED":U).
            ON WINDOW-RESIZED    PERSISTENT RUN onWindowResized IN THIS-PROCEDURE.
            ON HELP ANYWHERE     PERSISTENT RUN disp_help IN _h_uib.
        END TRIGGERS.

    CREATE FRAME ghFrame
        ASSIGN PARENT     = ghWin
               X          = 0
               Y          = 0
               WIDTH-P    = 160
               HEIGHT-P   = 100
               BOX        = FALSE
               SCROLLABLE = FALSE
               THREE-D    = TRUE.

    CREATE TEXT ghFltLbl
        ASSIGN FRAME        = ghFrame
               FORMAT       = "x(7)"
               SCREEN-VALUE = "Filtro:"
               X            = 4
               Y            = 6
               WIDTH-P      = 40.

    CREATE FILL-IN ghFilter
        ASSIGN FRAME     = ghFrame
               DATA-TYPE = "CHARACTER"
               FORMAT    = "x(256)"
               X         = 46
               Y         = 3
               WIDTH-P   = 100
               SENSITIVE = TRUE
               TOOLTIP   = "Digite parte do nome para filtrar procedures e functions"
        TRIGGERS:
            ON VALUE-CHANGED PERSISTENT RUN onFilterChanged IN THIS-PROCEDURE.
            ON RETURN        PERSISTENT RUN onFilterReturn  IN THIS-PROCEDURE.
            /* Os atalhos globais do AppBuilder (grptrig.i, ANYWHERE na
               janela) roubariam estas teclas do campo de filtro. */
            ON "DEL"    PERSISTENT RUN noop IN THIS-PROCEDURE.
            ON "CTRL-X" PERSISTENT RUN noop IN THIS-PROCEDURE.
            ON "CTRL-C" PERSISTENT RUN noop IN THIS-PROCEDURE.
            ON "CTRL-V" PERSISTENT RUN noop IN THIS-PROCEDURE.
            ON "CTRL-Z" PERSISTENT RUN noop IN THIS-PROCEDURE.
        END TRIGGERS.

    CREATE QUERY ghQuery.
    ghQuery:SET-BUFFERS(BUFFER ttNode:HANDLE).
    ghQuery:QUERY-PREPARE("FOR EACH ttNode BY ttNode.iOrd":U).

    CREATE BROWSE ghBrowse
        ASSIGN FRAME            = ghFrame
               QUERY            = ghQuery
               X                = 0
               Y                = 28
               WIDTH-P          = 150
               HEIGHT-P         = 60
               SEPARATORS       = FALSE
               ROW-MARKERS      = FALSE
               READ-ONLY        = TRUE
               COLUMN-RESIZABLE = FALSE
        TRIGGERS:
            ON DEFAULT-ACTION PERSISTENT RUN onOpenNode     IN THIS-PROCEDURE.
            ON ROW-DISPLAY    PERSISTENT RUN onRowDisplay   IN THIS-PROCEDURE.
            ON ENTRY          PERSISTENT RUN onBrowseEntry  IN THIS-PROCEDURE.
        END TRIGGERS.

    ghCol = ghBrowse:ADD-LIKE-COLUMN("ttNode.cDisplay":U).

    RUN layoutWidgets.

    ASSIGN ghFrame:VISIBLE    = TRUE
           ghFltLbl:VISIBLE   = TRUE
           ghFilter:VISIBLE   = TRUE
           ghBrowse:SENSITIVE = TRUE
           ghBrowse:VISIBLE   = TRUE
           NO-ERROR.

    ASSIGN _P._tv-proc = THIS-PROCEDURE.

    IF gcFileName = "" THEN
        gcFileName = (IF _P._SAVE-AS-FILE <> ? AND _P._SAVE-AS-FILE <> "" THEN _P._SAVE-AS-FILE ELSE _U._LABEL).
    RUN setColumnLabel.
END PROCEDURE.

PROCEDURE layoutWidgets PRIVATE:
    DEFINE VARIABLE iW AS INTEGER NO-UNDO.
    DEFINE VARIABLE iH AS INTEGER NO-UNDO.

    IF NOT VALID-HANDLE(ghWin) OR NOT VALID-HANDLE(ghFrame) THEN RETURN.

    ASSIGN iW = ghWin:WIDTH-P
           iH = ghWin:HEIGHT-P.
    IF iW < 150 OR iH < 80 THEN RETURN.   /* janela pequena demais */

    /* Encolhe os filhos primeiro para o frame sempre caber na janela. */
    ASSIGN ghBrowse:HEIGHT-P = 40
           ghBrowse:WIDTH-P  = 100
           ghFilter:WIDTH-P  = 60
           NO-ERROR.

    ASSIGN ghFrame:WIDTH-P          = iW
           ghFrame:HEIGHT-P         = iH
           ghFrame:VIRTUAL-WIDTH-P  = iW
           ghFrame:VIRTUAL-HEIGHT-P = iH
           NO-ERROR.

    ASSIGN ghFilter:WIDTH-P  = iW - ghFilter:X - 4
           ghBrowse:WIDTH-P  = iW
           ghBrowse:HEIGHT-P = iH - ghBrowse:Y
           NO-ERROR.

    IF VALID-HANDLE(ghCol) THEN
        ASSIGN ghCol:WIDTH-P = MAX(iW - 24, 40) NO-ERROR.
END PROCEDURE.

PROCEDURE onWindowResized:
    /* Mantém o comportamento padrão do AppBuilder (_rszwind.p atualiza _L)
       e depois ajusta nossos widgets. FALSE = não marca o arquivo como
       alterado, como no TreeView original. */
    RUN adeuib/_rszwind.p (FALSE) NO-ERROR.
    RUN layoutWidgets.
END PROCEDURE.

PROCEDURE setColumnLabel PRIVATE:
    DEFINE VARIABLE cLbl AS CHARACTER NO-UNDO.

    IF NOT VALID-HANDLE(ghCol) THEN RETURN.
    cLbl = REPLACE(gcFileName, "~\":U, "/":U).
    IF NUM-ENTRIES(cLbl, "/":U) > 1 THEN
        cLbl = ENTRY(NUM-ENTRIES(cLbl, "/":U), cLbl, "/":U).
    IF cLbl = ? OR cLbl = "" THEN cLbl = "Seções".
    ghCol:LABEL = cLbl NO-ERROR.
END PROCEDURE.

/* ===================================================================== */
/*  Montagem da lista                                                     */
/* ===================================================================== */

PROCEDURE buildNodes PRIVATE:
    DEFINE VARIABLE iOrd     AS INTEGER   NO-UNDO.
    DEFINE VARIABLE cFlt     AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cSelSec  AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cSelEvt  AS CHARACTER NO-UNDO.
    DEFINE VARIABLE lHdrSel  AS LOGICAL   NO-UNDO.
    DEFINE VARIABLE cSelGrp  AS CHARACTER NO-UNDO.
    DEFINE VARIABLE rWin     AS RECID     NO-UNDO.

    DEFINE BUFFER bP FOR _P.

    IF glBuilding OR NOT VALID-HANDLE(ghBrowse) THEN RETURN.
    glBuilding = TRUE.

    /* Lembra a linha selecionada para reposicionar depois. */
    IF ghBrowse:NUM-SELECTED-ROWS > 0 THEN DO:
        ghBrowse:FETCH-SELECTED-ROW(1) NO-ERROR.
        IF AVAILABLE ttNode THEN
            ASSIGN cSelSec = ttNode.cSection
                   cSelEvt = ttNode.cEvent
                   lHdrSel = ttNode.lHeader
                   cSelGrp = ttNode.cGroup.
    END.

    ghQuery:QUERY-CLOSE() NO-ERROR.
    EMPTY TEMP-TABLE ttNode.

    FIND bP WHERE RECID(bP) = gpRecid NO-ERROR.
    IF AVAILABLE bP THEN DO:
        ASSIGN rWin = bP._u-recid
               cFlt = TRIM(ghFilter:SCREEN-VALUE).
        IF cFlt = ? THEN cFlt = "".

        IF cFlt = "" OR INDEX("Procedure Settings":U, cFlt) > 0 THEN DO:
            iOrd = iOrd + 1.
            CREATE ttNode.
            ASSIGN ttNode.iOrd     = iOrd
                   ttNode.cGroup   = "SETTINGS":U
                   ttNode.cName    = "Procedure Settings":U
                   ttNode.cDisplay = "    Procedure Settings...":U
                   ttNode.cSection = "_SETTINGS":U
                   ttNode.cEvent   = "_SETTINGS":U.
        END.
        RUN addCustom ("Definitions":U, "_DEFINITIONS":U, rWin, cFlt, INPUT-OUTPUT iOrd).
        RUN addCustom ("Main Block":U,  "_MAIN-BLOCK":U,  rWin, cFlt, INPUT-OUTPUT iOrd).
        RUN addGroup  ("PROC":U, "_PROCEDURE":U, "Procedures":U, glProcOpen, rWin, cFlt, INPUT-OUTPUT iOrd).
        RUN addGroup  ("FUNC":U, "_FUNCTION":U,  "Functions":U,  glFuncOpen, rWin, cFlt, INPUT-OUTPUT iOrd).
    END.

    ghQuery:QUERY-OPEN() NO-ERROR.

    IF cSelSec <> "" OR lHdrSel THEN DO:
        IF lHdrSel THEN
            FIND FIRST ttNode WHERE ttNode.lHeader AND ttNode.cGroup = cSelGrp NO-ERROR.
        ELSE
            FIND FIRST ttNode WHERE ttNode.cSection = cSelSec
                                AND ttNode.cEvent   = cSelEvt NO-ERROR.
        IF AVAILABLE ttNode THEN
            ghQuery:REPOSITION-TO-ROWID(ROWID(ttNode)) NO-ERROR.
    END.

    glBuilding = FALSE.
END PROCEDURE.

PROCEDURE addCustom PRIVATE:
    DEFINE INPUT        PARAMETER pcName  AS CHARACTER NO-UNDO.
    DEFINE INPUT        PARAMETER pcEvent AS CHARACTER NO-UNDO.
    DEFINE INPUT        PARAMETER prWin   AS RECID     NO-UNDO.
    DEFINE INPUT        PARAMETER pcFlt   AS CHARACTER NO-UNDO.
    DEFINE INPUT-OUTPUT PARAMETER piOrd   AS INTEGER   NO-UNDO.

    DEFINE BUFFER bTrg  FOR _TRG.
    DEFINE BUFFER bNode FOR ttNode.

    IF pcFlt <> "" AND INDEX(pcName, pcFlt) = 0 THEN RETURN.

    FIND FIRST bTrg WHERE bTrg._wRECID   = prWin
                      AND bTrg._tSECTION = "_CUSTOM":U
                      AND bTrg._tEVENT   = pcEvent
                      AND bTrg._STATUS  <> "DELETED":U NO-ERROR.
    IF NOT AVAILABLE bTrg THEN RETURN.

    piOrd = piOrd + 1.
    CREATE bNode.
    ASSIGN bNode.iOrd     = piOrd
           bNode.cGroup   = "CUSTOM":U
           bNode.lHeader  = FALSE
           bNode.cName    = pcName
           bNode.cDisplay = "    ":U + pcName
           bNode.cSection = "_CUSTOM":U
           bNode.cEvent   = pcEvent
           bNode.rTrg     = RECID(bTrg).
END PROCEDURE.

PROCEDURE addGroup PRIVATE:
    DEFINE INPUT        PARAMETER pcGroup   AS CHARACTER NO-UNDO.
    DEFINE INPUT        PARAMETER pcSection AS CHARACTER NO-UNDO.
    DEFINE INPUT        PARAMETER pcTitle   AS CHARACTER NO-UNDO.
    DEFINE INPUT        PARAMETER plOpen    AS LOGICAL   NO-UNDO.
    DEFINE INPUT        PARAMETER prWin     AS RECID     NO-UNDO.
    DEFINE INPUT        PARAMETER pcFlt     AS CHARACTER NO-UNDO.
    DEFINE INPUT-OUTPUT PARAMETER piOrd     AS INTEGER   NO-UNDO.

    DEFINE VARIABLE iHdr  AS INTEGER   NO-UNDO.
    DEFINE VARIABLE iCnt  AS INTEGER   NO-UNDO.
    DEFINE VARIABLE cName AS CHARACTER NO-UNDO.
    DEFINE VARIABLE lShow AS LOGICAL   NO-UNDO.

    DEFINE BUFFER bTrg  FOR _TRG.
    DEFINE BUFFER bNode FOR ttNode.

    lShow = plOpen OR pcFlt <> "".

    piOrd = piOrd + 1.
    iHdr  = piOrd.
    CREATE bNode.
    ASSIGN bNode.iOrd     = iHdr
           bNode.cGroup   = pcGroup
           bNode.lHeader  = TRUE
           bNode.cName    = pcTitle
           bNode.cSection = "":U
           bNode.cEvent   = "":U.

    FOR EACH bTrg WHERE bTrg._wRECID   = prWin
                    AND bTrg._tSECTION = pcSection
                    AND bTrg._STATUS  <> "DELETED":U
                    BY bTrg._tEVENT:

        IF pcSection = gcSkipSec AND bTrg._tEVENT = gcSkipEvt THEN NEXT.

        cName = bTrg._tEVENT.
        IF pcSection = gcRenSec AND cName = gcRenOld THEN cName = gcRenNew.

        IF pcFlt <> "" AND INDEX(cName, pcFlt) = 0 THEN NEXT.

        iCnt = iCnt + 1.
        IF NOT lShow THEN NEXT.

        piOrd = piOrd + 1.
        CREATE bNode.
        ASSIGN bNode.iOrd     = piOrd
               bNode.cGroup   = pcGroup
               bNode.lHeader  = FALSE
               bNode.cName    = cName
               bNode.cDisplay = {&INDENT} + cName
               bNode.cSection = pcSection
               bNode.cEvent   = cName
               bNode.rTrg     = RECID(bTrg).
    END.

    FIND bNode WHERE bNode.iOrd = iHdr.
    bNode.cDisplay = (IF lShow THEN "[-] ":U ELSE "[+] ":U)
                   + pcTitle + " (":U + STRING(iCnt) + ")":U.
END PROCEDURE.

PROCEDURE selectNode PRIVATE:
    DEFINE INPUT PARAMETER pcSection AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER pcEvent   AS CHARACTER NO-UNDO.

    IF NOT VALID-HANDLE(ghQuery) THEN RETURN.
    FIND FIRST ttNode WHERE ttNode.cSection = pcSection
                        AND ttNode.cEvent   = pcEvent NO-ERROR.
    IF AVAILABLE ttNode THEN
        ghQuery:REPOSITION-TO-ROWID(ROWID(ttNode)) NO-ERROR.
END PROCEDURE.

/* ===================================================================== */
/*  Eventos da janela                                                     */
/* ===================================================================== */

PROCEDURE onRowDisplay:
    IF AVAILABLE ttNode AND VALID-HANDLE(ghCol) THEN
        ghCol:FONT = (IF ttNode.lHeader THEN 6 ELSE ?) NO-ERROR.
END PROCEDURE.

PROCEDURE onBrowseEntry:
    /* Ao voltar para a janela, reflete alterações feitas no Section Editor. */
    RUN buildNodes.
END PROCEDURE.

PROCEDURE onFilterChanged:
    RUN buildNodes.
END PROCEDURE.

PROCEDURE onFilterReturn:
    IF VALID-HANDLE(ghBrowse) THEN
        APPLY "ENTRY":U TO ghBrowse.
END PROCEDURE.

PROCEDURE toggleGroup PRIVATE:
    DEFINE INPUT PARAMETER pcGroup AS CHARACTER NO-UNDO.

    CASE pcGroup:
        WHEN "PROC":U THEN glProcOpen = NOT glProcOpen.
        WHEN "FUNC":U THEN glFuncOpen = NOT glFuncOpen.
    END CASE.
    RUN buildNodes.
END PROCEDURE.

PROCEDURE onOpenNode:
    DEFINE VARIABLE rTrg AS RECID NO-UNDO.

    IF ghBrowse:NUM-SELECTED-ROWS = 0 THEN RETURN.
    ghBrowse:FETCH-SELECTED-ROW(1) NO-ERROR.
    IF NOT AVAILABLE ttNode THEN RETURN.

    IF ttNode.lHeader THEN DO:
        RUN toggleGroup (ttNode.cGroup).
        RETURN.
    END.

    IF ttNode.cGroup = "SETTINGS":U THEN DO:
        RUN chooseProcSettings.
        RETURN.
    END.

    rTrg = ttNode.rTrg.
    FIND _TRG WHERE RECID(_TRG) = rTrg NO-ERROR.
    IF NOT AVAILABLE _TRG OR _TRG._STATUS = "DELETED":U THEN DO:
        RUN buildNodes.
        RETURN.
    END.

    /* O Section Editor abre no _h_win atual: garante que é esta janela. */
    IF _h_win <> ghWin THEN
        ASSIGN _h_win = ghWin.

    /* Mesmo caminho do _tview.w original (adeuib/_seltrg.p, comando
       "_EDIT"): posiciona o Section Editor no registro _TRG. */
    ASSIGN _err_recid = RECID(_TRG).
    RUN call_sew IN _h_uib ("SE_ERROR":U) NO-ERROR.
    ASSIGN _err_recid = ?.
END PROCEDURE.

PROCEDURE chooseProcSettings:
    /* Mesma ação do item Procedure Settings... do menu do AppBuilder. */
    IF NOT VALID-HANDLE(ghWin) THEN RETURN.
    IF _h_win <> ghWin THEN
        ASSIGN _h_win = ghWin.
    RUN choose_proc_settings IN _h_uib NO-ERROR.
    RUN buildNodes.
END PROCEDURE.

PROCEDURE noop:
    /* Só impede que os atalhos globais da janela tratem a tecla. */
END PROCEDURE.
