(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PtpBmcaFramePriorityCalc
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   PTP 最佳主时钟（BMCA）数据集比较。
 *   按 priority1、clockClass、accuracy、priority2、clockIdentity 的字典序逐级比较，
 *   返回哪一方更优，供从钟选主与主备切换。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2008 第 9.3.4 节 BMCA 数据集比较算法（字典序）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : priority1/2 0..255；clockClass 0..255；accuracy 0..255；clockId 低 16 位
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nPri1A            : INT ｜ A 的 priority1
// [IN] nClassA           : INT ｜ A 的 clockClass
// [IN] nAccA             : INT ｜ A 的 accuracy
// [IN] nPri2A            : INT ｜ A 的 priority2
// [IN] nIdA              : INT ｜ A 的 clockIdentity 低 16 位
// [IN] nPri1B            : INT ｜ B 的 priority1
// [IN] nClassB           : INT ｜ B 的 clockClass
// [IN] nAccB             : INT ｜ B 的 accuracy
// [IN] nPri2B            : INT ｜ B 的 priority2
// [IN] nIdB              : INT ｜ B 的 clockIdentity 低 16 位
// [OUT] bAIsBetter        : BOOL ｜ A 更优
// [OUT] nDecideLevel      : INT ｜ 判定级 1..5，0 相等
// 计算口径 / formula: 逐级比较 pri1→class→acc→pri2→id（小者优），先分者胜
// 调用示例 / usage:
//   nLvl := FC_DL_PtpBmcaFramePriorityCalc(p1a, cA, aA, p2a, iA, p1b, cB, aB, p2b, iB, bA);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PtpBmcaFramePriorityCalc : INT
VAR_INPUT
        nPri1A  : INT ;  // A priority1
        nClassA : INT ;  // A clockClass
        nAccA   : INT ;  // A accuracy
        nPri2A  : INT ;  // A priority2
        nIdA    : INT ;  // A clockId 低16位
        nPri1B  : INT ;  // B priority1
        nClassB : INT ;  // B clockClass
        nAccB   : INT ;  // B accuracy
        nPri2B  : INT ;  // B priority2
        nIdB    : INT ;  // B clockId 低16位

END_VAR
VAR_OUTPUT
        bAIsBetter  : BOOL ;  // A 更优
        nDecideLevel: INT  ;  // 判定级

END_VAR
        bAIsBetter := FALSE;
        nDecideLevel := 0;
        IF (nPri1A < 0) OR (nPri1A > 255) OR (nPri1B < 0) OR (nPri1B > 255) THEN
            FC_DL_PtpBmcaFramePriorityCalc := 0;
            RETURN;
        END_IF;
        (* 第 1 级：priority1 *)
        IF nPri1A < nPri1B THEN
            bAIsBetter := TRUE;
            nDecideLevel := 1;
            FC_DL_PtpBmcaFramePriorityCalc := 1;
            RETURN;
        ELSIF nPri1A > nPri1B THEN
            nDecideLevel := 1;
            FC_DL_PtpBmcaFramePriorityCalc := 1;
            RETURN;
        END_IF;
        (* 第 2 级：clockClass *)
        IF nClassA < nClassB THEN
            bAIsBetter := TRUE;
            nDecideLevel := 2;
            FC_DL_PtpBmcaFramePriorityCalc := 2;
            RETURN;
        ELSIF nClassA > nClassB THEN
            nDecideLevel := 2;
            FC_DL_PtpBmcaFramePriorityCalc := 2;
            RETURN;
        END_IF;
        (* 第 3 级：accuracy *)
        IF nAccA < nAccB THEN
            bAIsBetter := TRUE;
            nDecideLevel := 3;
            FC_DL_PtpBmcaFramePriorityCalc := 3;
            RETURN;
        ELSIF nAccA > nAccB THEN
            nDecideLevel := 3;
            FC_DL_PtpBmcaFramePriorityCalc := 3;
            RETURN;
        END_IF;
        (* 第 4 级：priority2 *)
        IF nPri2A < nPri2B THEN
            bAIsBetter := TRUE;
            nDecideLevel := 4;
            FC_DL_PtpBmcaFramePriorityCalc := 4;
            RETURN;
        ELSIF nPri2A > nPri2B THEN
            nDecideLevel := 4;
            FC_DL_PtpBmcaFramePriorityCalc := 4;
            RETURN;
        END_IF;
        (* 第 5 级：clockIdentity，小者胜（无符号比较） *)
        IF nIdA < nIdB THEN
            bAIsBetter := TRUE;
        END_IF;
        nDecideLevel := 5;
        FC_DL_PtpBmcaFramePriorityCalc := 5;
END_FUNCTION
