(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagForkliftBatteryHealth
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Diag ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   叉车动力电池健康度诊断。
 *   由满充容量、标称容量、循环次数与内阻增长量合成健康度评分，
 *   低于阈值给出更换建议并按严重度分级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据动力电池 SOH = 实测容量/标称容量 与内阻增长联合判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 实测容量 0..1000 Ah；标称容量 0..1000 Ah；循环数 0..10000；内阻增长 0..200 %
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rCapNowAh         : REAL ｜ 实测满充容量 Ah
// [IN] rCapNomAh         : REAL ｜ 标称容量 Ah
// [IN] iCycles           : DINT ｜ 累计循环次数
// [IN] rResGrowPct       : REAL ｜ 内阻增长 %
// [IN] rWarnSoh          : REAL ｜ 告警 SOH 阈值 %
// [OUT] rSohPct           : REAL ｜ 容量 SOH %
// [OUT] rScore            : REAL ｜ 综合健康评分 0..100
// [OUT] iGrade            : DINT ｜ 分级 0=健康 1=注意 2=建议更换
// [OUT] bReplace          : BOOL ｜ 建议更换
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: SOH=CapNow/CapNom*100；Score=SOH*0.6+(100-ResGrow)*0.25+循环余量*0.15
// 调用示例 / usage:
//   fbBat(bEn := TRUE, rCapNowAh := 460.0, rCapNomAh := 500.0, iCycles := 1200, rResGrowPct := 30.0, rWarnSoh := 80.0);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagForkliftBatteryHealth
VAR_INPUT
    bEn         : BOOL   ; // 使能
    rCapNowAh   : REAL   ; // 实测满充容量 Ah
    rCapNomAh   : REAL   ; // 标称容量 Ah
    iCycles     : DINT   ; // 累计循环次数
    rResGrowPct : REAL   ; // 内阻增长 %
    rWarnSoh    : REAL   ; // 告警 SOH 阈值 %

END_VAR
VAR_OUTPUT
    rSohPct     : REAL   ; // 容量 SOH %
    rScore      : REAL   ; // 综合健康评分 0..100
    iGrade      : DINT   ; // 分级 0=健康 1=注意 2=建议更换
    bReplace    : BOOL   ; // 建议更换
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        rCycLeft : REAL ;  // 循环余量评分
END_VAR
        bOk := FALSE;
        IF (rCapNomAh <= 0.0) OR (rCapNowAh < 0.0) THEN
            RETURN;
        END_IF;
        IF (iCycles < 0) OR (iCycles > 10000) THEN
            RETURN;
        END_IF;
        IF (rResGrowPct < 0.0) OR (rResGrowPct > 200.0) THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            RETURN;
        END_IF;
        rSohPct := rCapNowAh / rCapNomAh * 100.0;
        (* 循环余量按 3000 次为寿命上限线性折算 *)
        rCycLeft := 100.0 - DINT_TO_REAL(iCycles) / 3000.0 * 100.0;
        IF rCycLeft < 0.0 THEN
            rCycLeft := 0.0;
        END_IF;
        (* 三项加权：容量 0.6、内阻 0.25、循环 0.15 *)
        rScore := rSohPct * 0.6 + (100.0 - rResGrowPct) * 0.25 + rCycLeft * 0.15;
        IF rScore < 0.0 THEN
            rScore := 0.0;
        ELSIF rScore > 100.0 THEN
            rScore := 100.0;
        END_IF;
        IF (rSohPct < rWarnSoh) OR (rScore < 60.0) THEN
            iGrade := 2;
            bReplace := TRUE;
        ELSIF (rSohPct < rWarnSoh + 10.0) OR (rScore < 75.0) THEN
            iGrade := 1;
            bReplace := FALSE;
        ELSE
            iGrade := 0;
            bReplace := FALSE;
        END_IF;
END_FUNCTION_BLOCK
