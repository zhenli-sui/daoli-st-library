(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameMuxSelect
 * 类型 (Type)           : FC（多路复用信号段选择：mux 值 → 有效信号组）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : DBC 里一帧常靠"复用器"字段在同一位置承载不同含义
 *                         （mux=0 是状态、mux=1 是设定值…）。本件按当前 mux
 *                         值给出应解析的组号，并做两件防错：① 表里同一 mux 值
 *                         被两组声明 → 判冲突（矩阵写重了）；② 当前 mux 值
 *                         无组声明 → 判未定义而不是悄悄用 0 组。
 *                         现场价值：复用解析错组，画面上的"设定值"其实是状态位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Vector DBC 文件格式说明
 *                         （multiplexer switch / mux value 语义）独立实现；
 *                         未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : aMuxTab[i] = 第 i 组的 mux 码，负值表示该组未启用；
 *                         nCount ≤ 32；重叠与未命中都返回 nGroup=-1。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nMuxValue : INT ｜ 复用器字段当前值（0~255）
// [IN   ] aMuxTab   : ARRAY[0..31] OF INT ｜ 各组声明的 mux 码，-1=该组不用
// [IN   ] nCount    : INT ｜ 有效组数 1~32
// [OUT  ] nGroup    : INT ｜ 命中组号；-1=未命中，-2=表内冲突
// [OUT  ] bConflict : BOOL｜ 同一 mux 码被多组声明
// [OUT  ] bValid    : BOOL｜ 入参合法（nMuxValue 0~255、nCount 1~32）
// 调用示例 / usage: FC_DL_CanFrameMuxSelect(nMuxValue := nRxMux, aMuxTab := aMuxDef,
//   nCount := 4, nGroup => nGrp, bConflict => bCf, bValid => bOk);
//   IF bOk AND (nGrp >= 0) THEN 按 nGrp 解析对应信号组 END_IF
// 扫描周期 / scan:   纯函数；每帧一次，32 组最坏 32 次比较
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameMuxSelect : INT
VAR_INPUT
    nMuxValue : INT;
    aMuxTab   : ARRAY[0..31] OF INT;
    nCount    : INT;
END_VAR
VAR_OUTPUT
    nGroup    : INT;
    bConflict : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    i     : INT;
    j     : INT;
    nHit  : INT;
    nCnt  : INT;
END_VAR

FC_DL_CanFrameMuxSelect := 0;
nGroup := -1;
bConflict := FALSE;
bValid := FALSE;

IF (nMuxValue >= 0) AND (nMuxValue <= 255) AND (nCount >= 1) AND (nCount <= 32) THEN
    bValid := TRUE;
    nCnt := nCount;
    (* 1) 先查表内冲突：同一 mux 码被两组声明 → 矩阵错，必须先修表 *)
    FOR i := 0 TO nCnt - 1 DO
        IF aMuxTab[i] >= 0 THEN
            FOR j := i + 1 TO nCnt - 1 DO
                IF aMuxTab[j] = aMuxTab[i] THEN
                    bConflict := TRUE;
                END_IF
            END_FOR
        END_IF
    END_FOR

    (* 2) 再取命中组：冲突时不下结论，避免按错组解析 *)
    IF bConflict THEN
        nGroup := -2;
    ELSE
        nHit := -1;
        FOR i := 0 TO nCnt - 1 DO
            IF (aMuxTab[i] = nMuxValue) AND (nHit < 0) THEN
                nHit := i;
            END_IF
        END_FOR
        nGroup := nHit;
    END_IF
END_IF

END_FUNCTION
