; REWORK - include\ui_theme.inc

UI_WIDTH                = 78
UI_INNER_WIDTH          = 76

CH_DBL_TL               = 201
CH_DBL_H                = 205
CH_DBL_TR               = 187
CH_DBL_V                = 186
CH_DBL_BL               = 200
CH_DBL_BR               = 188

CH_SGL_TL               = 218
CH_SGL_H                = 196
CH_SGL_TR               = 191
CH_SGL_V                = 179
CH_SGL_BL               = 192
CH_SGL_BR               = 217
CH_SGL_LT               = 195
CH_SGL_RT               = 180

CH_BLOCK_FULL           = 219
CH_BLOCK_LIGHT          = 176
CH_ARROW_RIGHT          = 16
CH_BULLET_SQ            = 254
CH_CHECKMARK            = 251

CLR_DEFAULT             = lightGray + (black * 16)
CLR_WHITE               = white + (black * 16)
CLR_DIM                 = gray + (black * 16)
CLR_CARD_BORDER         = cyan + (black * 16)
CLR_CARD_TITLE          = yellow + (black * 16)
CLR_ACCENT              = lightCyan + (black * 16)
CLR_OK                  = lightGreen + (black * 16)
CLR_WARN                = yellow + (black * 16)
CLR_ERR                 = lightRed + (black * 16)

CLR_RIBBON              = white + (blue * 16)
CLR_MENU_SELECTED       = black + (lightCyan * 16)
CLR_MENU_NORMAL         = white + (black * 16)

CLR_BADGE_ACTIVE        = black + (lightGreen * 16)
CLR_BADGE_PAUSED        = black + (yellow * 16)
CLR_BADGE_STOPPED       = white + (red * 16)

.data
g_hUiStdIn              DWORD 0
g_hUiStdOut             DWORD 0

szUiWaitFooter          BYTE "  Press [Enter], [Space] or [Esc] to return...                                ", 0

.code

UiSetAttr PROC USES eax,
    attrVal:DWORD

    mov eax, attrVal
    call SetTextColor
    ret
UiSetAttr ENDP

UiSetCursorVisible PROC USES eax,
    bShow:DWORD

    LOCAL cci:CONSOLE_CURSOR_INFO

    cmp g_hUiStdOut, 0
    jne @haveOut
    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    mov g_hUiStdOut, eax
@haveOut:
    mov cci.dwSize, 20
    mov eax, bShow
    mov cci.bVisible, eax
    INVOKE SetConsoleCursorInfo, g_hUiStdOut, ADDR cci
    ret
UiSetCursorVisible ENDP

UiInitConsole PROC USES eax
    INVOKE SetConsoleOutputCP, CP_OEM_437
    INVOKE GetStdHandle, STD_INPUT_HANDLE
    mov g_hUiStdIn, eax
    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    mov g_hUiStdOut, eax
    INVOKE UiSetCursorVisible, FALSE
    INVOKE UiSetAttr, CLR_DEFAULT
    ret
UiInitConsole ENDP

UiRepeatChar PROC USES eax ecx,
    chByte:BYTE,
    count:DWORD

    mov ecx, count
    test ecx, ecx
    jz  @done
    mov al, chByte
@lp:
    call WriteChar
    loop @lp
@done:
    ret
UiRepeatChar ENDP

UiFastClearScreen PROC USES eax ebx edx
    LOCAL csbi:CONSOLE_SCREEN_BUFFER_INFO
    LOCAL cellsToClear:DWORD
    LOCAL writtenCnt:DWORD
    LOCAL homeCoord:COORD

    cmp g_hUiStdOut, 0
    jne @querySize
    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    mov g_hUiStdOut, eax

@querySize:
    mov homeCoord.X, 0
    mov homeCoord.Y, 0

    INVOKE GetConsoleScreenBufferInfo, g_hUiStdOut, ADDR csbi
    test eax, eax
    jz  @fallbackPos

    movzx eax, csbi.dwSize.X

    movzx ebx, csbi.srWindow.Bottom
    add ebx, 15
    cmp ebx, 60
    jae @calcCells
    mov ebx, 60
@calcCells:
    mul ebx
    mov cellsToClear, eax

    INVOKE FillConsoleOutputCharacterA, g_hUiStdOut, ' ', cellsToClear, 0, ADDR writtenCnt
    INVOKE FillConsoleOutputAttribute, g_hUiStdOut, CLR_DEFAULT, cellsToClear, 0, ADDR writtenCnt

@fallbackPos:
    INVOKE SetConsoleCursorPosition, g_hUiStdOut, homeCoord
    ret
UiFastClearScreen ENDP

UiDrawTopRibbonMode PROC USES eax edx,
    pTitle:PTR BYTE,
    pSubRight:PTR BYTE,
    bClear:DWORD

    LOCAL len1:DWORD
    LOCAL len2:DWORD
    LOCAL padMid:DWORD
    LOCAL homeCoord:COORD

    INVOKE UiSetAttr, CLR_DEFAULT
    cmp bClear, 0
    je  @homeCursor
    INVOKE UiFastClearScreen
    jmp @drawBanner

@homeCursor:
    mov homeCoord.X, 0
    mov homeCoord.Y, 0
    INVOKE SetConsoleCursorPosition, g_hUiStdOut, homeCoord

@drawBanner:
    INVOKE UiSetAttr, CLR_RIBBON
    mov al, ' '
    call WriteChar
    mov al, CH_BULLET_SQ
    call WriteChar
    mov al, ' '
    call WriteChar

    mov edx, pTitle
    call WriteString
    INVOKE StrLenSafe, pTitle
    add eax, 3
    mov len1, eax

    mov len2, 0
    mov eax, pSubRight
    test eax, eax
    jz  @fillRest
    INVOKE StrLenSafe, pSubRight
    mov len2, eax

@fillRest:
    mov eax, UI_WIDTH
    sub eax, len1
    sub eax, len2
    sub eax, 1
    cmp eax, 1
    jge @padOk
    mov eax, 1
@padOk:
    mov padMid, eax
    INVOKE UiRepeatChar, ' ', padMid

    cmp len2, 0
    je  @trailSpace
    mov edx, pSubRight
    call WriteString
@trailSpace:
    mov al, ' '
    call WriteChar
    INVOKE UiSetAttr, CLR_DEFAULT
    call Crlf
    ret
UiDrawTopRibbonMode ENDP

UiDrawTopRibbon PROC,
    pTitle:PTR BYTE,
    pSubRight:PTR BYTE

    INVOKE UiDrawTopRibbonMode, pTitle, pSubRight, 1
    ret
UiDrawTopRibbon ENDP

UiDrawFooterBar PROC USES eax edx,
    pHelpText:PTR BYTE

    INVOKE UiSetAttr, CLR_RIBBON
    INVOKE WritePaddedString, pHelpText, UI_WIDTH
    INVOKE UiSetAttr, CLR_DEFAULT
    call Crlf
    ret
UiDrawFooterBar ENDP

UiCardTop PROC USES eax ebx ecx edx,
    pCardTitle:PTR BYTE

    LOCAL tLen:DWORD

    INVOKE UiSetAttr, CLR_CARD_BORDER
    mov al, CH_SGL_TL
    call WriteChar
    mov al, CH_SGL_H
    call WriteChar
    mov al, ' '
    call WriteChar

    INVOKE UiSetAttr, CLR_CARD_TITLE
    mov edx, pCardTitle
    call WriteString
    INVOKE StrLenSafe, pCardTitle
    mov tLen, eax

    INVOKE UiSetAttr, CLR_CARD_BORDER
    mov al, ' '
    call WriteChar

    mov eax, UI_WIDTH
    sub eax, 5
    sub eax, tLen
    cmp eax, 1
    jge @drawRule
    mov eax, 1
@drawRule:
    INVOKE UiRepeatChar, CH_SGL_H, eax
    mov al, CH_SGL_TR
    call WriteChar
    INVOKE UiSetAttr, CLR_DEFAULT
    call Crlf
    ret
UiCardTop ENDP

UiCardDivider PROC USES eax
    INVOKE UiSetAttr, CLR_CARD_BORDER
    mov al, CH_SGL_LT
    call WriteChar
    INVOKE UiRepeatChar, CH_SGL_H, UI_INNER_WIDTH
    mov al, CH_SGL_RT
    call WriteChar
    INVOKE UiSetAttr, CLR_DEFAULT
    call Crlf
    ret
UiCardDivider ENDP

UiCardBottom PROC USES eax
    INVOKE UiSetAttr, CLR_CARD_BORDER
    mov al, CH_SGL_BL
    call WriteChar
    INVOKE UiRepeatChar, CH_SGL_H, UI_INNER_WIDTH
    mov al, CH_SGL_BR
    call WriteChar
    INVOKE UiSetAttr, CLR_DEFAULT
    call Crlf
    ret
UiCardBottom ENDP

UiCardLeft PROC USES eax
    INVOKE UiSetAttr, CLR_CARD_BORDER
    mov al, CH_SGL_V
    call WriteChar
    mov al, ' '
    call WriteChar
    INVOKE UiSetAttr, CLR_DEFAULT
    ret
UiCardLeft ENDP

UiCardRight PROC USES eax
    INVOKE UiSetAttr, CLR_CARD_BORDER
    mov al, ' '
    call WriteChar
    mov al, CH_SGL_V
    call WriteChar
    INVOKE UiSetAttr, CLR_DEFAULT
    call Crlf
    ret
UiCardRight ENDP

UiCardTextLine PROC USES eax,
    pText:PTR BYTE,
    textAttr:DWORD

    INVOKE UiCardLeft
    INVOKE UiSetAttr, textAttr
    INVOKE WritePaddedString, pText, 74
    INVOKE UiCardRight
    ret
UiCardTextLine ENDP

UiDrawBlockBar12 PROC USES eax ebx ecx edx,
    pctVal:DWORD

    mov eax, pctVal
    cmp eax, 100
    jbe @bounded
    mov eax, 100
@bounded:
    imul eax, 12
    xor edx, edx
    mov ebx, 100
    div ebx

    test eax, eax
    jnz @haveBlocks
    cmp pctVal, 0
    je  @haveBlocks
    mov eax, 1
@haveBlocks:
    mov ebx, eax
    mov ecx, 12

    INVOKE UiSetAttr, CLR_ACCENT
@fillLp:
    test ecx, ecx
    jz  @doneBar
    cmp ebx, 0
    je  @emptyPart
    mov al, CH_BLOCK_FULL
    call WriteChar
    dec ebx
    dec ecx
    jmp @fillLp

@emptyPart:
    INVOKE UiSetAttr, CLR_DIM
@emptyLp:
    test ecx, ecx
    jz  @doneBar
    mov al, CH_BLOCK_LIGHT
    call WriteChar
    dec ecx
    jmp @emptyLp

@doneBar:
    INVOKE UiSetAttr, CLR_DEFAULT
    ret
UiDrawBlockBar12 ENDP

UiDrawMenuRow PROC USES eax edx,
    pRowText:PTR BYTE,
    isSelected:DWORD

    INVOKE UiCardLeft
    cmp isSelected, 1
    jne @normalRow

    INVOKE UiSetAttr, CLR_MENU_SELECTED
    mov al, ' '
    call WriteChar
    mov al, CH_ARROW_RIGHT
    call WriteChar
    mov al, ' '
    call WriteChar
    INVOKE WritePaddedString, pRowText, 71
    INVOKE UiCardRight
    ret

@normalRow:
    INVOKE UiSetAttr, CLR_MENU_NORMAL
    mov al, ' '
    call WriteChar
    call WriteChar
    call WriteChar
    INVOKE WritePaddedString, pRowText, 71
    INVOKE UiCardRight
    ret
UiDrawMenuRow ENDP

UiWaitKeyAction PROC USES ebx ecx
    LOCAL ir:INPUT_RECORD
    LOCAL eventsRead:DWORD
    LOCAL vkCode:DWORD
    LOCAL chAscii:DWORD

    cmp g_hUiStdIn, 0
    jne @pollLoop
    INVOKE GetStdHandle, STD_INPUT_HANDLE
    mov g_hUiStdIn, eax

@pollLoop:
    mov eventsRead, 0
    INVOKE ReadConsoleInput, g_hUiStdIn, ADDR ir, 1, ADDR eventsRead
    test eax, eax
    jz  @fallbackExit
    cmp eventsRead, 0
    je  @pollLoop

    cmp ir.EventType, KEY_EVENT
    jne @pollLoop
    cmp ir.Event.bKeyDown, 0
    je  @pollLoop

    movzx eax, ir.Event.wVirtualKeyCode

    cmp eax, VK_SHIFT
    je  @pollLoop
    cmp eax, VK_CONTROL
    je  @pollLoop
    cmp eax, VK_MENU
    je  @pollLoop
    cmp eax, VK_CAPITAL
    je  @pollLoop
    cmp eax, VK_LSHIFT
    je  @pollLoop
    cmp eax, VK_RSHIFT
    je  @pollLoop
    cmp eax, VK_LCONTROL
    je  @pollLoop
    cmp eax, VK_RCONTROL
    je  @pollLoop
    cmp eax, VK_LMENU
    je  @pollLoop
    cmp eax, VK_RMENU
    je  @pollLoop

    mov vkCode, eax

    movzx eax, ir.Event.uChar.AsciiChar
    call CharToUpperAL
    movzx edx, al
    mov eax, vkCode
    ret

@fallbackExit:
    mov eax, VK_ESCAPE
    xor edx, edx
    ret
UiWaitKeyAction ENDP

UiWaitKeyTimeout PROC USES ebx ecx,
    timeoutMs:DWORD

    LOCAL ir:INPUT_RECORD
    LOCAL numPending:DWORD
    LOCAL eventsRead:DWORD
    LOCAL slicesLeft:DWORD
    LOCAL vkCode:DWORD

    cmp g_hUiStdIn, 0
    jne @calcSlices
    INVOKE GetStdHandle, STD_INPUT_HANDLE
    mov g_hUiStdIn, eax

@calcSlices:
    mov eax, timeoutMs
    xor edx, edx
    mov ebx, 50
    div ebx
    test eax, eax
    jnz @setSlices
    mov eax, 1
@setSlices:
    mov slicesLeft, eax

@checkQueue:
    mov numPending, 0
    INVOKE GetNumberOfConsoleInputEvents, g_hUiStdIn, ADDR numPending
    test eax, eax
    jz  @sleepSlice
    cmp numPending, 0
    je  @sleepSlice

    mov eventsRead, 0
    INVOKE ReadConsoleInput, g_hUiStdIn, ADDR ir, 1, ADDR eventsRead
    test eax, eax
    jz  @sleepSlice
    cmp eventsRead, 0
    je  @sleepSlice

    cmp ir.EventType, KEY_EVENT
    jne @checkQueue
    cmp ir.Event.bKeyDown, 0
    je  @checkQueue

    movzx eax, ir.Event.wVirtualKeyCode
    cmp eax, VK_SHIFT
    je  @checkQueue
    cmp eax, VK_CONTROL
    je  @checkQueue
    cmp eax, VK_MENU
    je  @checkQueue
    cmp eax, VK_CAPITAL
    je  @checkQueue
    cmp eax, VK_LSHIFT
    je  @checkQueue
    cmp eax, VK_RSHIFT
    je  @checkQueue
    cmp eax, VK_LCONTROL
    je  @checkQueue
    cmp eax, VK_RCONTROL
    je  @checkQueue
    cmp eax, VK_LMENU
    je  @checkQueue
    cmp eax, VK_RMENU
    je  @checkQueue

    mov vkCode, eax
    movzx eax, ir.Event.uChar.AsciiChar
    call CharToUpperAL
    movzx edx, al
    mov eax, vkCode
    ret

@sleepSlice:
    cmp slicesLeft, 0
    je  @timedOut
    dec slicesLeft
    INVOKE Sleep, 50
    jmp @checkQueue

@timedOut:
    xor eax, eax
    xor edx, edx
    ret
UiWaitKeyTimeout ENDP

UiWaitBackKey PROC USES eax edx
    INVOKE UiDrawFooterBar, ADDR szUiWaitFooter
@waitLp:
    call UiWaitKeyAction
    cmp eax, VK_RETURN
    je  @done
    cmp eax, VK_ESCAPE
    je  @done
    cmp eax, VK_SPACE
    je  @done
    cmp eax, VK_BACK
    je  @done
    cmp edx, '0'
    je  @done
    cmp edx, 'B'
    je  @done
    jmp @waitLp
@done:
    ret
UiWaitBackKey ENDP

UiPromptTextLine PROC USES ebx ecx edx edi,
    pPrompt:PTR BYTE,
    pOutBuf:PTR BYTE,
    maxChars:DWORD

    LOCAL ir:INPUT_RECORD
    LOCAL eventsRead:DWORD
    LOCAL curLen:DWORD
    LOCAL vk:DWORD
    LOCAL chRaw:BYTE

    cmp g_hUiStdIn, 0
    jne @initEdit
    INVOKE GetStdHandle, STD_INPUT_HANDLE
    mov g_hUiStdIn, eax

@initEdit:
    mov edi, pOutBuf
    mov BYTE PTR [edi], 0
    mov curLen, 0

    INVOKE UiSetCursorVisible, TRUE
    INVOKE UiSetAttr, CLR_ACCENT
    mov edx, pPrompt
    call WriteString
    INVOKE UiSetAttr, CLR_WHITE

@keyLp:
    mov eventsRead, 0
    INVOKE ReadConsoleInput, g_hUiStdIn, ADDR ir, 1, ADDR eventsRead
    test eax, eax
    jz  @cancelEdit
    cmp eventsRead, 0
    je  @keyLp

    cmp ir.EventType, KEY_EVENT
    jne @keyLp
    cmp ir.Event.bKeyDown, 0
    je  @keyLp

    movzx eax, ir.Event.wVirtualKeyCode
    mov vk, eax
    mov al, ir.Event.uChar.AsciiChar
    mov chRaw, al

    cmp vk, VK_ESCAPE
    je  @cancelEdit
    cmp vk, VK_RETURN
    je  @submitEdit
    cmp vk, VK_BACK
    je  @doBackspace

    mov al, chRaw
    cmp al, 32
    jb  @keyLp
    cmp al, 126
    ja  @keyLp

    mov eax, curLen
    cmp eax, maxChars
    jae @keyLp

    mov dl, chRaw
    mov [edi + eax], dl
    inc eax
    mov BYTE PTR [edi + eax], 0
    mov curLen, eax

    mov al, chRaw
    call WriteChar
    jmp @keyLp

@doBackspace:
    cmp curLen, 0
    je  @keyLp
    dec curLen
    mov eax, curLen
    mov BYTE PTR [edi + eax], 0
    mov al, 8
    call WriteChar
    mov al, ' '
    call WriteChar
    mov al, 8
    call WriteChar
    jmp @keyLp

@submitEdit:
    call Crlf
    INVOKE TrimWhitespace, pOutBuf
    INVOKE UiSetCursorVisible, FALSE
    INVOKE UiSetAttr, CLR_DEFAULT
    mov eax, 1
    ret

@cancelEdit:
    mov BYTE PTR [edi], 0
    call Crlf
    INVOKE UiSetCursorVisible, FALSE
    INVOKE UiSetAttr, CLR_DEFAULT
    xor eax, eax
    ret
UiPromptTextLine ENDP
