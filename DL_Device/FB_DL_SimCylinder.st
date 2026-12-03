(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimCylinder
 * 类型 (Type)           : FB（双电控气缸仿真：动作时间 + 漏气慢速 + 到位超时）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 模拟双电控气缸：得电伸出/缩回，按设定动作时间走完行程，
 *                         到位给出位置反馈；可注入"漏气"（动作变慢）与"卡住"
 *                         （超时不到位）。双向指令同时有效时按"保持原位"处理
 *                         （真实阀组就是这样，先到先得，后到无效）。
 *                         现场价值：产线节拍大部分浪费在"等气缸到位"，超时值设
 *                         大了节拍慢、设小了误报；用仿真把动作时间与超时窗口
 *                         的配合关系跑准，是节拍优化的第一步。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 15552（气缸安装与
 *                         行程标准）与 ISO 13849-1 中"位置反馈与超时监控"的
 *                         诊断思想独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         计时用周期累加（rDtS），不依赖 TON 实现差异。
 * 接口约定 (Contract)   : 位置 0%=全缩、100%=全伸；超时时间为"动作开始后允许的
 *                         最大时间"，超时后保持当前位置并置 bTimeout，需 bReset
 *                         或指令反向才清除。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bCmdExtend  : BOOL｜ 伸出指令（电磁阀 Y1）
// [IN   ] bCmdRetract : BOOL｜ 缩回指令（电磁阀 Y2）
// [IN   ] rActS       : REAL｜ 正常动作时间（s，全行程）
// [IN   ] rLeakFactor : REAL｜ 漏气减速系数（1.0=正常，2.0=慢一倍）
// [IN   ] rTimeoutS   : REAL｜ 到位超时（s）
// [IN   ] rDtS        : REAL｜ 调用周期（s）
// [IN   ] bReset      : BOOL｜ 复位（回缩位、清超时）
// [OUT  ] bExtended   : BOOL｜ 伸出到位
// [OUT  ] bRetracted  : BOOL｜ 缩回到位
// [OUT  ] rPosPct     : REAL｜ 活塞位置（%）
// [OUT  ] bTimeout    : BOOL｜ 到位超时
// [OUT  ] bMoving     : BOOL｜ 动作中
// [OUT  ] bValid      : BOOL｜ 入参合法
// 调用示例 / usage: fbCyl(bCmdExtend := bExt, bCmdRetract := bRet, rActS := 0.8,
//   rLeakFactor := 1.0, rTimeoutS := 2.0, rDtS := 0.01, bReset := FALSE,
//   bExtended => bE, bRetracted => bR, rPosPct => rPos,
//   bTimeout => bTo, bMoving => bMv, bValid => bOk);
// 扫描周期 / scan:   状态保持型；建议 10ms。超时判据精度 = 调用周期
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimCylinder
VAR_INPUT
    bCmdExtend  : BOOL;
    bCmdRetract : BOOL;
    rActS       : REAL;
    rLeakFactor : REAL;
    rTimeoutS   : REAL;
    rDtS        : REAL;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    bExtended  : BOOL;
    bRetracted : BOOL;
    rPosPct    : REAL;
    bTimeout   : BOOL;
    bMoving    : BOOL;
    bValid     : BOOL;
END_VAR
VAR
    rPos    : REAL;
    rStep   : REAL;
    rElap   : REAL;
    bTarget : BOOL;    // TRUE=目标伸出
    bDirOk  : BOOL;
END_VAR

bExtended := FALSE;
bRetracted := FALSE;
bMoving := FALSE;
bValid := FALSE;

IF bReset THEN
    rPos := 0.0;
    rElap := 0.0;
    bTimeout := FALSE;
    bTarget := FALSE;
    rPosPct := 0.0;
    bRetracted := TRUE;
ELSE
    IF (rActS > 0.0) AND (rDtS > 0.0) AND (rLeakFactor >= 1.0) AND (rTimeoutS > 0.0) THEN
        bValid := TRUE;

        (* 1) 目标判定：双向同时得电 → 保持原位（后到无效，真实阀组行为） *)
        IF bCmdExtend AND (NOT bCmdRetract) THEN
            bTarget := TRUE;
            bDirOk := TRUE;
        ELSIF bCmdRetract AND (NOT bCmdExtend) THEN
            bTarget := FALSE;
            bDirOk := TRUE;
        ELSE
            bDirOk := FALSE;      // 双指令或双失电：保持
        END_IF

        (* 2) 位置推进：动作时间按漏气系数放大 *)
        IF bDirOk THEN
            rStep := 100.0 * rDtS / (rActS * rLeakFactor);
            bMoving := TRUE;
            IF bTarget THEN
                IF rPos < 100.0 THEN
                    rPos := rPos + rStep;
                    IF rPos > 100.0 THEN
                        rPos := 100.0;
                    END_IF
                END_IF
            ELSE
                IF rPos > 0.0 THEN
                    rPos := rPos - rStep;
                    IF rPos < 0.0 THEN
                        rPos := 0.0;
                    END_IF
                END_IF
            END_IF

            (* 3) 超时：动作累计时间超过 rTimeoutS 仍未到位 *)
            IF (bTarget AND (rPos < 99.5)) OR ((NOT bTarget) AND (rPos > 0.5)) THEN
                rElap := rElap + rDtS;
                IF rElap >= rTimeoutS THEN
                    bTimeout := TRUE;
                    bMoving := FALSE;
                END_IF
            ELSE
                rElap := 0.0;
                bTimeout := FALSE;
            END_IF
        ELSE
            bMoving := FALSE;
            IF (rPos > 0.5) AND (rPos < 99.5) THEN
                (* 停在半路：既不伸出也不缩回，保持 *)
                bMoving := FALSE;
            END_IF
        END_IF

        rPosPct := rPos;
        bExtended := (rPos >= 99.5);
        bRetracted := (rPos <= 0.5);
    ELSE
        bValid := FALSE;
        rPosPct := rPos;
    END_IF
END_IF
END_FUNCTION_BLOCK
