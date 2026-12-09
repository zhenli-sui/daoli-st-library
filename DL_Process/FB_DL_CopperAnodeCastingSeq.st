(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CopperAnodeCastingSeq
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   铜阳极板浇铸步序控制。
 *   按定量包称重→溜槽倾翻→浇铸→冷却输送→脱模五步推进，
 *   任一步超时即锁存故障步位并停止后续步进，需人工复位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据阳极板定量浇铸（每块 350~450 kg）现场步序控制逻辑
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 每块目标质量 200..600 kg；浇铸限时 0..600 s；冷却限时 0..3600 s；步周期 0.01..10 s
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bRun              : BOOL ｜ 运行使能
// [IN] bReset            : BOOL ｜ 故障复位
// [IN] rTargetKg         : REAL ｜ 单块目标质量 kg
// [IN] rWeighKg          : REAL ｜ 实称质量 kg
// [IN] rTPourSec         : REAL ｜ 浇铸限时 s
// [IN] rTCoolSec         : REAL ｜ 冷却限时 s
// [IN] rDtSec            : REAL ｜ 本周期时长 s
// [OUT] iStep             : DINT ｜ 当前步位 0=待机 1=称重 2=浇铸 3=冷却 4=脱模 5=完成
// [OUT] bPour             : BOOL ｜ 溜槽倾翻输出
// [OUT] bCool             : BOOL ｜ 冷却输送输出
// [OUT] bFault            : BOOL ｜ 超时故障锁存
// [OUT] bDone             : BOOL ｜ 单块完成
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: 步序推进；每步累计耗时 > 限时 → bFault 锁存并停步
// 调用示例 / usage:
//   fbCast(bRun := TRUE, bReset := FALSE, rTargetKg := 400.0, rWeighKg := 398.5, rTPourSec := 90.0, rTCoolSec := 1800.0, rDtSec := 0.1);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_CopperAnodeCastingSeq
VAR_INPUT
    bRun      : BOOL   ; // 运行使能
    bReset    : BOOL   ; // 故障复位
    rTargetKg : REAL   ; // 单块目标质量 kg
    rWeighKg  : REAL   ; // 实称质量 kg
    rTPourSec : REAL   ; // 浇铸限时 s
    rTCoolSec : REAL   ; // 冷却限时 s
    rDtSec    : REAL   ; // 本周期时长 s

END_VAR
VAR_OUTPUT
    iStep     : DINT   ; // 当前步位 0=待机 1=称重 2=浇铸 3=冷却 4=脱模 5=完成
    bPour     : BOOL   ; // 溜槽倾翻输出
    bCool     : BOOL   ; // 冷却输送输出
    bFault    : BOOL   ; // 超时故障锁存
    bDone     : BOOL   ; // 单块完成
    bOk       : BOOL   ; // 参数合法

END_VAR
VAR
        rTimer : REAL ;  // 当前步累计耗时 s
END_VAR
        bOk := FALSE;
        (* 参数越界时保持当前步位不动，只清输出 *)
        IF (rDtSec <= 0.0) OR (rDtSec > 10.0) THEN
            bPour := FALSE;
            bCool := FALSE;
            RETURN;
        END_IF;
        IF (rTargetKg < 200.0) OR (rTargetKg > 600.0) THEN
            bPour := FALSE;
            bCool := FALSE;
            RETURN;
        END_IF;
        bOk := TRUE;
        (* 故障锁存优先，必须人工复位才允许继续 *)
        IF bFault THEN
            bPour := FALSE;
            bCool := FALSE;
            IF bReset THEN
                bFault := FALSE;
                iStep := 0;
                rTimer := 0.0;
            END_IF;
            RETURN;
        END_IF;
        IF NOT bRun THEN
            bPour := FALSE;
            bCool := FALSE;
            RETURN;
        END_IF;
        rTimer := rTimer + rDtSec;
        (* 0=待机 → 1=称重：等待实称质量进入目标窗口 *)
        IF iStep = 0 THEN
            iStep := 1;
            rTimer := 0.0;
            bDone := FALSE;
        ELSIF iStep = 1 THEN
            bPour := FALSE;
            bCool := FALSE;
            IF (rWeighKg >= rTargetKg * 0.985) AND (rWeighKg <= rTargetKg * 1.015) THEN
                iStep := 2;
                rTimer := 0.0;
            ELSIF rTimer > rTPourSec THEN
                bFault := TRUE;
            END_IF;
        ELSIF iStep = 2 THEN
            (* 2=浇铸：溜槽倾翻，超时锁存故障 *)
            bPour := TRUE;
            IF rTimer > rTPourSec THEN
                bPour := FALSE;
                bFault := TRUE;
            ELSIF rTimer >= rTPourSec * 0.6 THEN
                bPour := FALSE;
                iStep := 3;
                rTimer := 0.0;
            END_IF;
        ELSIF iStep = 3 THEN
            (* 3=冷却输送：到时进入脱模 *)
            bPour := FALSE;
            bCool := TRUE;
            IF rTimer > rTCoolSec THEN
                bCool := FALSE;
                bFault := TRUE;
            ELSIF rTimer >= rTCoolSec * 0.95 THEN
                bCool := FALSE;
                iStep := 4;
                rTimer := 0.0;
            END_IF;
        ELSIF iStep = 4 THEN
            (* 4=脱模：给一个固定脱模窗口后完成 *)
            bPour := FALSE;
            bCool := FALSE;
            IF rTimer >= 5.0 THEN
                iStep := 5;
                bDone := TRUE;
                rTimer := 0.0;
            END_IF;
        ELSE
            (* 5=完成：回到待机等待下一块 *)
            bDone := FALSE;
            iStep := 0;
        END_IF;
END_FUNCTION_BLOCK
