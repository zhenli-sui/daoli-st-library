(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriGreenhouseHeatLoadCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   温室夜间加热负荷估算。
 *   按围护结构传热系数、内外温差、保温幕覆盖率与风附加系数估算加热功率，
 *   用于夜间加温机组投切台数决策与能耗预算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据园艺设施围护结构传热（U 值法）与保温幕节能率的通行工程算法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 面积 10..100000 m²；U 值 0.5..10 W/(m²·K)；温差 0..40 K；覆盖率 0..90 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rAreaM2           : REAL ｜ 温室覆盖面积 m²
// [IN] rUvalue           : REAL ｜ 围护传热系数 W/(m²·K)
// [IN] rTempIn           : REAL ｜ 室内目标温度 ℃
// [IN] rTempOut          : REAL ｜ 室外夜间温度 ℃
// [IN] rCoverPct         : REAL ｜ 保温幕覆盖率 %
// [IN] rWindFactor       : REAL ｜ 风附加系数（无风 1.0，强风 1.2 左右）
// [OUT] rHeatKw           : REAL ｜ 所需加热功率 kW
// [OUT] bNeedHeat         : BOOL ｜ 是否需要加热
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Q = U*A*(Tin-Tout)*(1-cover/100)*wind / 1000；负温差按 0 处理
// 调用示例 / usage:
//   bOk := FC_DL_AgriGreenhouseHeatLoadCalc(2000.0, 6.0, 18.0, 5.0, 60.0, 1.1, rKw, bHeat);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriGreenhouseHeatLoadCalc : BOOL
VAR_INPUT
        rAreaM2     : REAL ;  // 覆盖面积 m²
        rUvalue     : REAL ;  // 围护传热系数 W/(m²·K)
        rTempIn     : REAL ;  // 室内目标温度 ℃
        rTempOut    : REAL ;  // 室外夜间温度 ℃
        rCoverPct   : REAL ;  // 保温幕覆盖率 %
        rWindFactor : REAL ;  // 风附加系数

END_VAR
VAR_OUTPUT
        rHeatKw     : REAL ;  // 加热功率 kW
        bNeedHeat   : BOOL ;  // 需要加热
        bOk         : BOOL ;  // 参数合法

END_VAR
VAR
        rDt         : REAL ;  // 有效温差 K
        rQw         : REAL ;  // 热流 W
END_VAR
        rHeatKw := 0.0;
        bNeedHeat := FALSE;
        bOk := FALSE;
        (* 参数合法性：面积与 U 值必须为正，覆盖率限制在 0..90 *)
        IF (rAreaM2 <= 0.0) OR (rUvalue <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rCoverPct < 0.0) OR (rCoverPct > 90.0) THEN
            RETURN;
        END_IF;
        IF (rWindFactor < 0.5) OR (rWindFactor > 2.0) THEN
            RETURN;
        END_IF;
        (* 温差为负说明室内已高于目标，不需要加热 *)
        rDt := rTempIn - rTempOut;
        IF rDt <= 0.0 THEN
            bOk := TRUE;
            RETURN;
        END_IF;
        (* 保温幕按线性削减有效传热面积比例 *)
        rQw := rUvalue * rAreaM2 * rDt * (1.0 - rCoverPct / 100.0) * rWindFactor;
        rHeatKw := rQw / 1000.0;
        bNeedHeat := rHeatKw > 1.0;
        bOk := TRUE;
        FC_DL_AgriGreenhouseHeatLoadCalc := bOk;
END_FUNCTION
