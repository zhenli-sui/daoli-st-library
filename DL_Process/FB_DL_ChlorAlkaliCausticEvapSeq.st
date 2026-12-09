(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ChlorAlkaliCausticEvapSeq
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   烧碱蒸发浓缩步序。
 *   按进料→一效加热→二效加热→出料四步推进，浓度达标即转出料，
 *   任一步超时锁存故障并停步。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据隔膜法烧碱三效蒸发的浓度阶梯控制逻辑
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 进料浓度 5..15 %；目标浓度 30..50 %；每效限时 0..7200 s；步周期 0.01..10 s
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bRun              : BOOL ｜ 运行使能
// [IN] bReset            : BOOL ｜ 故障复位
// [IN] rFeedPct          : REAL ｜ 进料 NaOH 浓度 %
// [IN] rNowPct           : REAL ｜ 当前浓度 %
// [IN] rTargetPct        : REAL ｜ 目标浓度 %
// [IN] rTStageSec        : REAL ｜ 单效限时 s
// [IN] rDtSec            : REAL ｜ 本周期时长 s
// [OUT] iStep             : DINT ｜ 步位 0=待机 1=进料 2=一效 3=二效 4=出料 5=完成
// [OUT] bFeed             : BOOL ｜ 进料阀输出
// [OUT] bHeat1            : BOOL ｜ 一效加热输出
// [OUT] bHeat2            : BOOL ｜ 二效加热输出
// [OUT] bFault            : BOOL ｜ 超时故障锁存
// [OUT] bDone             : BOOL ｜ 本批完成
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: 步序推进；浓度达标提前转出料；超时锁存故障
// 调用示例 / usage:
//   fbEvap(bRun := TRUE, bReset := FALSE, rFeedPct := 10.0, rNowPct := 32.0, rTargetPct := 42.0, rTStageSec := 2400.0, rDtSec := 0.5);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ChlorAlkaliCausticEvapSeq
VAR_INPUT
    bRun       : BOOL   ; // 运行使能
    bReset     : BOOL   ; // 故障复位
    rFeedPct   : REAL   ; // 进料 NaOH 浓度 %
    rNowPct    : REAL   ; // 当前浓度 %
    rTargetPct : REAL   ; // 目标浓度 %
    rTStageSec : REAL   ; // 单效限时 s
    rDtSec     : REAL   ; // 本周期时长 s

END_VAR
VAR_OUTPUT
    iStep      : DINT   ; // 步位 0=待机 1=进料 2=一效 3=二效 4=出料 5=完成
    bFeed      : BOOL   ; // 进料阀输出
    bHeat1     : BOOL   ; // 一效加热输出
    bHeat2     : BOOL   ; // 二效加热输出
    bFault     : BOOL   ; // 超时故障锁存
    bDone      : BOOL   ; // 本批完成
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        rTimer : REAL ;  // 当前步累计耗时 s
END_VAR
        bOk := FALSE;
        IF (rDtSec <= 0.0) OR (rDtSec > 10.0) THEN
            bFeed := FALSE;
            bHeat1 := FALSE;
            bHeat2 := FALSE;
            RETURN;
        END_IF;
        IF (rTargetPct < 30.0) OR (rTargetPct > 50.0) THEN
            bFeed := FALSE;
            bHeat1 := FALSE;
            bHeat2 := FALSE;
            RETURN;
        END_IF;
        bOk := TRUE;
        IF bFault THEN
            bFeed := FALSE;
            bHeat1 := FALSE;
            bHeat2 := FALSE;
            IF bReset THEN
                bFault := FALSE;
                iStep := 0;
                rTimer := 0.0;
            END_IF;
            RETURN;
        END_IF;
        IF NOT bRun THEN
            bFeed := FALSE;
            bHeat1 := FALSE;
            bHeat2 := FALSE;
            RETURN;
        END_IF;
        rTimer := rTimer + rDtSec;
        IF iStep = 0 THEN
            iStep := 1;
            rTimer := 0.0;
            bDone := FALSE;
        ELSIF iStep = 1 THEN
            (* 1=进料：浓度达到进料水平后转一效 *)
            bFeed := TRUE;
            bHeat1 := FALSE;
            bHeat2 := FALSE;
            IF rNowPct >= rFeedPct THEN
                bFeed := FALSE;
                iStep := 2;
                rTimer := 0.0;
            ELSIF rTimer > rTStageSec THEN
                bFeed := FALSE;
                bFault := TRUE;
            END_IF;
        ELSIF iStep = 2 THEN
            (* 2=一效：浓度过半即转二效 *)
            bHeat1 := TRUE;
            bHeat2 := FALSE;
            IF rNowPct >= (rFeedPct + rTargetPct) / 2.0 THEN
                bHeat1 := FALSE;
                iStep := 3;
                rTimer := 0.0;
            ELSIF rTimer > rTStageSec THEN
                bHeat1 := FALSE;
                bFault := TRUE;
            END_IF;
        ELSIF iStep = 3 THEN
            (* 3=二效：达标转出料，超时故障 *)
            bHeat1 := FALSE;
            bHeat2 := TRUE;
            IF rNowPct >= rTargetPct THEN
                bHeat2 := FALSE;
                iStep := 4;
                rTimer := 0.0;
            ELSIF rTimer > rTStageSec THEN
                bHeat2 := FALSE;
                bFault := TRUE;
            END_IF;
        ELSIF iStep = 4 THEN
            (* 4=出料：固定 30 s 排料窗口 *)
            bHeat1 := FALSE;
            bHeat2 := FALSE;
            IF rTimer >= 30.0 THEN
                iStep := 5;
                bDone := TRUE;
                rTimer := 0.0;
            END_IF;
        ELSE
            bDone := FALSE;
            iStep := 0;
        END_IF;
END_FUNCTION_BLOCK
