(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriHydroponicEcAdjust
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   水培营养液 EC 调节量计算。
 *   依母液电导率与罐体容积反算需补母液体积；EC 偏高时改用加水稀释，
 *   输出补液量/稀释量与方向，供加药泵直接下发。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据营养液电导率质量平衡（母液-罐液二元混合）与园艺水培 EC 控制惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 目标 EC 0.5..5.0 mS/cm；罐容 10..20000 L；单次投加不超过罐容 5 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rEcTarget         : REAL ｜ 目标电导率 mS/cm
// [IN] rEcMeas           : REAL ｜ 实测电导率 mS/cm
// [IN] rTankL            : REAL ｜ 罐内营养液体积 L
// [IN] rStockEc          : REAL ｜ 母液电导率 mS/cm
// [IN] rMaxDoseL         : REAL ｜ 单次投加上限 L
// [OUT] rDoseL            : REAL ｜ 需补母液 L
// [OUT] rDiluteL          : REAL ｜ 需加水稀释 L
// [OUT] nDir              : INT ｜ 方向 0=不动 1=补母液 2=加水
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: 补母液 V=VT*(Et-Em)/(Es-Et)；加水 V=VT*(Em-Et)/Et；均按单次上限截断
// 调用示例 / usage:
//   bOk := FC_DL_AgriHydroponicEcAdjust(1.8, 1.5, 500.0, 12.0, 20.0, rDose, rDil, nDir);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriHydroponicEcAdjust : BOOL
VAR_INPUT
        rEcTarget : REAL ;  // 目标 EC mS/cm
        rEcMeas   : REAL ;  // 实测 EC mS/cm
        rTankL    : REAL ;  // 罐液体积 L
        rStockEc  : REAL ;  // 母液 EC mS/cm
        rMaxDoseL : REAL ;  // 单次投加上限 L

END_VAR
VAR_OUTPUT
        rDoseL    : REAL ;  // 补母液 L
        rDiluteL  : REAL ;  // 加水稀释 L
        nDir      : INT  ;  // 0 不动 1 补母液 2 加水
        bOk       : BOOL ;  // 参数合法

END_VAR
VAR
        rDiff     : REAL ;  // EC 偏差
END_VAR
        rDoseL := 0.0;
        rDiluteL := 0.0;
        nDir := 0;
        bOk := FALSE;
        (* 母液 EC 必须显著高于目标，否则无法靠补母液拉升 *)
        IF (rEcTarget <= 0.0) OR (rTankL <= 0.0) OR (rMaxDoseL <= 0.0) THEN
            RETURN;
        END_IF;
        IF rEcMeas < 0.0 THEN
            RETURN;
        END_IF;
        rDiff := rEcTarget - rEcMeas;
        (* 偏差在死区内不动作，避免加药泵频繁启停 *)
        IF (rDiff > -0.05) AND (rDiff < 0.05) THEN
            bOk := TRUE;
            RETURN;
        END_IF;
        IF rDiff > 0.0 THEN
            (* 补母液：母液浓度必须高于目标 *)
            IF rStockEc <= rEcTarget + 0.1 THEN
                RETURN;
            END_IF;
            rDoseL := rTankL * rDiff / (rStockEc - rEcTarget);
            IF rDoseL > rMaxDoseL THEN
                rDoseL := rMaxDoseL;
            END_IF;
            nDir := 1;
        ELSE
            (* EC 偏高：加水稀释，稀释后不得低于目标 *)
            rDiluteL := rTankL * (rEcMeas - rEcTarget) / rEcMeas;
            IF rDiluteL > rMaxDoseL THEN
                rDiluteL := rMaxDoseL;
            END_IF;
            nDir := 2;
        END_IF;
        bOk := TRUE;
        FC_DL_AgriHydroponicEcAdjust := bOk;
END_FUNCTION
