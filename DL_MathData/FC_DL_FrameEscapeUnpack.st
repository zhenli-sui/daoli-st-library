(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameEscapeUnpack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 与 FrameEscapePack 配对的去转义解包：把 ESC 转义序列还原成
 *                         原始字节，遇到未转义终止符即结束。三类异常必须能报出来——
 *                         帧尾悬空 ESC（线被拔断）、非法转义对（噪声位翻转）、载荷溢出
 *                         （对端实现有 bug），三者混报成「解析失败」会让现场无法定位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASCII 异步串行帧 DLE 转义的逆变换
 *                         规则与 IEC 61131-3 第 3 版数组语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         无平台相关类型。
 * 接口约定 (Contract)   : 返回值为解出的载荷长度；bFrameEnd=TRUE 表示见到终止符（帧完整），
 *                         FALSE 表示缓冲内尚未成帧（应继续收）；任一异常置 bErr 并按
 *                         已解出部分返回，不丢弃前序数据（便于看现场到底收到什么）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aIn   : ARRAY[0..511] OF BYTE ｜ 收到的帧字节（可含前导噪声）
// [IN   ] nLen  : INT ｜ aIn 有效长度，0..512
// [IN_OUT] aOut : ARRAY[0..255] OF BYTE ｜ 还原后的载荷
// [OUT  ] bFrameEnd : BOOL ｜ TRUE = 已遇到终止符
// [OUT  ] bErr  : BOOL ｜ 悬空 ESC / 非法转义 / 载荷溢出
// [OUT  ] nErrKind : INT ｜ 0 正常，1 悬空 ESC，2 非法转义对，3 载荷溢出
// [RET  ] 载荷长度 : INT
// 调用示例 / usage: nRx := FC_DL_FrameEscapeUnpack(aIn := aRxBuf, nLen := nRxCnt,
//   aOut := aPayload, bFrameEnd => bDone, bErr => bE, nErrKind => nEK);
//   IF bDone AND NOT bE THEN fbParse(bNew := TRUE); END_IF
// 扫描周期 / scan:  FUNCTION 无状态；每次串口中断/task 把缓冲整体喂一次即可，可重复调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FrameEscapeUnpack : INT
VAR_INPUT
    aIn  : ARRAY[0..511] OF BYTE;
    nLen : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..255] OF BYTE;
END_VAR
VAR_OUTPUT
    bFrameEnd : BOOL;
    bErr      : BOOL;
    nErrKind  : INT;
END_VAR
VAR
    i      : INT;
    nOut   : INT;
    byCur  : BYTE;
    byNext : BYTE;
    byEsc  : BYTE;
    byTerm : BYTE;
    bStop  : BOOL;
END_VAR

bFrameEnd := FALSE;
bErr := FALSE;
nErrKind := 0;
FC_DL_FrameEscapeUnpack := 0;
byEsc := 16#10;
byTerm := 16#03;

IF (nLen < 0) OR (nLen > 512) THEN
    bErr := TRUE;
    nErrKind := 3;
    RETURN;
END_IF;

nOut := 0;
bStop := FALSE;
i := 0;
WHILE (i < nLen) AND (NOT bStop) DO
    byCur := aIn[i];
    IF byCur = byEsc THEN
        IF (i + 1) >= nLen THEN
            (* 帧尾悬空 ESC：线被拔断或缓冲边界，等下一批字节 *)
            bErr := TRUE;
            nErrKind := 1;
            bStop := TRUE;
        ELSE
            byNext := aIn[i + 1];
            IF (byNext = byEsc) OR (byNext = byTerm) THEN
                IF nOut > 255 THEN
                    bErr := TRUE;
                    nErrKind := 3;
                    bStop := TRUE;
                ELSE
                    aOut[nOut] := byNext;
                    nOut := nOut + 1;
                    i := i + 2;
                END_IF;
            ELSE
                (* 非法转义对：ESC 后跟了既非 ESC 也非 TERM 的字节 *)
                bErr := TRUE;
                nErrKind := 2;
                bStop := TRUE;
            END_IF;
        END_IF;
    ELSIF byCur = byTerm THEN
        bFrameEnd := TRUE;
        bStop := TRUE;
    ELSE
        IF nOut > 255 THEN
            bErr := TRUE;
            nErrKind := 3;
            bStop := TRUE;
        ELSE
            aOut[nOut] := byCur;
            nOut := nOut + 1;
            i := i + 1;
        END_IF;
    END_IF;
END_WHILE;

FC_DL_FrameEscapeUnpack := nOut;

END_FUNCTION
