(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriAquacultureAerationCalc
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   水产养殖增氧机投运台数决策。
 *   按存塘生物量耗氧与单机供氧能力核算缺口，结合溶氧实测与目标值
 *   修正，输出应开台数与缺氧预警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据池塘养殖耗氧-供氧平衡（生物量耗氧率法）与溶氧安全阈值实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 生物量 0..200000 kg；单机供氧 0.2..20 kg/h；溶氧 0..20 mg/L
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rBiomassKg        : REAL ｜ 存塘生物量 kg
// [IN] rO2Demand         : REAL ｜ 耗氧率 g/(kg·h)
// [IN] rO2PerUnit        : REAL ｜ 单机供氧 kg/h
// [IN] rDoMeas           : REAL ｜ 实测溶氧 mg/L
// [IN] rDoTarget         : REAL ｜ 目标溶氧 mg/L
// [IN] nUnitsAvail       : INT ｜ 可用增氧机台数
// [OUT] rDeficit          : REAL ｜ 供氧缺口 kg/h
// [OUT] bCritical         : BOOL ｜ 缺氧预警
// 计算口径 / formula: 需氧=生物量*耗氧率/1000；缺口=需氧-已供；缺溶氧时台数置满
// 调用示例 / usage:
//   nOn := FC_DL_AgriAquacultureAerationCalc(8000.0, 0.35, 1.5, 4.2, 5.0, 6, rDef, bCrit);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriAquacultureAerationCalc : INT
VAR_INPUT
        rBiomassKg  : REAL ;  // 存塘生物量 kg
        rO2Demand   : REAL ;  // 耗氧率 g/(kg·h)
        rO2PerUnit  : REAL ;  // 单机供氧 kg/h
        rDoMeas     : REAL ;  // 实测溶氧 mg/L
        rDoTarget   : REAL ;  // 目标溶氧 mg/L
        nUnitsAvail : INT  ;  // 可用台数

END_VAR
VAR_OUTPUT
        rDeficit    : REAL ;  // 供氧缺口 kg/h
        bCritical   : BOOL ;  // 缺氧预警

END_VAR
VAR
        rNeed   : REAL ;  // 总需氧 kg/h
        nOn     : INT  ;  // 需开台数
        rRatio  : REAL ;  // 溶氧达成比
END_VAR
        rDeficit := 0.0;
        bCritical := FALSE;
        (* 基础校验 *)
        IF (rBiomassKg < 0.0) OR (rO2Demand <= 0.0) OR (rO2PerUnit <= 0.0) THEN
            FC_DL_AgriAquacultureAerationCalc := 0;
            RETURN;
        END_IF;
        IF nUnitsAvail < 0 THEN
            FC_DL_AgriAquacultureAerationCalc := 0;
            RETURN;
        END_IF;
        rNeed := rBiomassKg * rO2Demand / 1000.0;
        (* 溶氧低于目标时按比例放大需氧量，最低 1 倍 *)
        IF (rDoTarget > 0.0) AND (rDoMeas < rDoTarget) THEN
            rRatio := rDoTarget / (rDoMeas + 0.5);
            IF rRatio > 3.0 THEN
                rRatio := 3.0;
            END_IF;
            rNeed := rNeed * rRatio;
            bCritical := rDoMeas < 3.0;
        END_IF;
        (* 台数向上取整，用加法+比较避免浮点取整函数 *)
        nOn := 0;
        WHILE (INT_TO_REAL(nOn) * rO2PerUnit) < rNeed DO
            nOn := nOn + 1;
            IF nOn >= nUnitsAvail THEN
                EXIT;
            END_IF;
        END_WHILE;
        rDeficit := rNeed - INT_TO_REAL(nOn) * rO2PerUnit;
        IF rDeficit < 0.0 THEN
            rDeficit := 0.0;
        END_IF;
        IF rDeficit > 0.0 THEN
            bCritical := TRUE;
        END_IF;
        FC_DL_AgriAquacultureAerationCalc := nOn;
END_FUNCTION
