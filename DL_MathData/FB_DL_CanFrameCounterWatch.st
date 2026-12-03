(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CanFrameCounterWatch
 * 类型 (Type)           : FB（滚动计数器监视：丢帧 / 重复帧 / 复位判定）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 安全相关报文常带 4~8 位滚动计数器。本件按模数判三种
 *                         异常：① 步进 ≠ +1 且 ≠ 0 → 丢帧，差值-1 为丢失数；
 *                         ② 步进 = 0 → 重复帧（重传或对端卡住）；③ 从高位掉到
 *                         0 但差值远超模数一半 → 对端复位（不是正常回绕）。
 *                         现场价值：EtherCAT/CANopen 之外的私有协议也靠这个发现
 *                         "数据是旧的"，比超时判据灵敏一个周期。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61784-3（功能安全通信
 *                         层：序列号、超时、计数器三类措施）与 CIA 301 心跳
 *                         机制思想独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         状态全在实例内，无全局变量。
 * 接口约定 (Contract)   : 首次调用只建立基准，不报丢帧；nMod 支持 2~256；
 *                         判"复位"阈值取模数一半，短窗口内连续两次复位只报一次。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nCounter : INT ｜ 本帧收到的计数器值（0 ~ nMod-1）
// [IN   ] nMod     : INT ｜ 计数器模数 2~256
// [IN   ] bEnable  : BOOL｜ FALSE 时清基准（换通道/重连后调用）
// [OUT  ] nLost    : INT ｜ 本次丢失帧数（0 表示未丢）
// [OUT  ] bDup     : BOOL｜ 重复帧（计数器未前进）
// [OUT  ] bReset   : BOOL｜ 疑似对端复位（计数器异常大幅回退）
// [OUT  ] bFirst   : BOOL｜ 本次是基准建立（无判定）
// 调用示例 / usage: fbCnt(nCounter := nRxCounter, nMod := 16, bEnable := bRxOk);
//   IF fbCnt.nLost > 0 THEN nLostTotal := nLostTotal + fbCnt.nLost; END_IF
//   IF fbCnt.bReset THEN 判通信重建 END_IF
// 扫描周期 / scan:   状态保持型；每收到一帧调用一次（不是每扫描周期调用），
//                     调用频率跟随报文周期（典型 10~100ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_CanFrameCounterWatch
VAR_INPUT
    nCounter : INT;
    nMod     : INT;
    bEnable  : BOOL;
END_VAR
VAR_OUTPUT
    nLost  : INT;
    bDup   : BOOL;
    bReset : BOOL;
    bFirst : BOOL;
END_VAR
VAR
    bInit    : BOOL;
    nLast    : INT;
    nStep    : INT;
    nHalf    : INT;
    bArgOk   : BOOL;
END_VAR

nLost := 0;
bDup := FALSE;
bReset := FALSE;
bFirst := FALSE;

bArgOk := (nMod >= 2) AND (nMod <= 256) AND (nCounter >= 0) AND (nCounter < nMod);

IF (NOT bEnable) OR (NOT bArgOk) THEN
    (* 通道失效或入参越界：清基准，恢复后从新基准起算，不补报历史丢帧 *)
    bInit := FALSE;
    nLast := 0;
ELSE
    IF NOT bInit THEN
        bInit := TRUE;
        nLast := nCounter;
        bFirst := TRUE;
    ELSE
        nStep := nCounter - nLast;
        nHalf := nMod / 2;

        IF nStep = 0 THEN
            bDup := TRUE;
        ELSIF nStep = 1 THEN
            nLost := 0;
        ELSIF nStep > 1 THEN
            nLost := nStep - 1;
        ELSE
            (* 负数：可能是正常回绕（差值为 1-nMod）也可能是复位 *)
            IF nStep = (1 - nMod) THEN
                nLost := 0;
            ELSIF nStep < -nHalf THEN
                bReset := TRUE;
            ELSE
                nLost := nMod + nStep - 1;
            END_IF
        END_IF

        IF nStep <> 0 THEN
            nLast := nCounter;
        END_IF
    END_IF
END_IF

IF bReset THEN
    (* 复位后计数器基准重建，避免连续报错 *)
    bInit := FALSE;
END_IF

END_FUNCTION_BLOCK
