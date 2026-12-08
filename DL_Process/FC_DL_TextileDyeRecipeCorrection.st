(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileDyeRecipeCorrection
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   修色补料的 Kubelka-Munk 单常数法补加比例。
 *   由标准样与实测样的反射率算 K/S，按 K/S 差与浴量给出补料百分比，
 *   并封顶单次补加，避免深色过补。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Kubelka-Munk 单常数理论 K/S=(1-R)²/(2R) 与修色补料经验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 反射率 0.01..0.99；浴量 10..30000 L；补加不超过 5 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rReflTarget       : REAL ｜ 标准样反射率 0~1
// [IN] rReflMeas         : REAL ｜ 实测反射率 0~1
// [IN] rBathL            : REAL ｜ 染浴体积 L
// [IN] rMaxAddPct        : REAL ｜ 单次补加上限 %
// [OUT] rKsTarget         : REAL ｜ 目标 K/S
// [OUT] rKsMeas           : REAL ｜ 实测 K/S
// [OUT] rAddPct           : REAL ｜ 补料 %
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: K/S=(1-R)²/(2R)；add=(KsT-KsM)/KsM*100，封顶 maxAdd
// 调用示例 / usage:
//   bOk := FC_DL_TextileDyeRecipeCorrection(0.22, 0.25, 2000.0, 5.0, rKsT, rKsM, rAdd);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileDyeRecipeCorrection : BOOL
VAR_INPUT
        rReflTarget : REAL ;  // 标准反射率 0~1
        rReflMeas   : REAL ;  // 实测反射率 0~1
        rBathL      : REAL ;  // 浴量 L
        rMaxAddPct  : REAL ;  // 补加上限 %

END_VAR
VAR_OUTPUT
        rKsTarget   : REAL ;  // 目标 K/S
        rKsMeas     : REAL ;  // 实测 K/S
        rAddPct     : REAL ;  // 补料 %
        bOk         : BOOL ;  // 参数合法

END_VAR
VAR
        rNumT : REAL ;  // 目标分子
        rNumM : REAL ;  // 实测分子
END_VAR
        rKsTarget := 0.0;
        rKsMeas := 0.0;
        rAddPct := 0.0;
        bOk := FALSE;
        (* 反射率必须落在开区间，端点会使 K/S 发散 *)
        IF (rReflTarget <= 0.01) OR (rReflTarget >= 0.99) THEN
            RETURN;
        END_IF;
        IF (rReflMeas <= 0.01) OR (rReflMeas >= 0.99) THEN
            RETURN;
        END_IF;
        IF (rBathL <= 0.0) OR (rMaxAddPct <= 0.0) THEN
            RETURN;
        END_IF;
        rNumT := 1.0 - rReflTarget;
        rNumM := 1.0 - rReflMeas;
        rKsTarget := rNumT * rNumT / (2.0 * rReflTarget);
        rKsMeas := rNumM * rNumM / (2.0 * rReflMeas);
        (* 实测比标准浅（K/S 小）才需要补染料 *)
        IF (rKsMeas > 0.001) AND (rKsTarget > rKsMeas) THEN
            rAddPct := (rKsTarget - rKsMeas) / rKsMeas * 100.0;
            IF rAddPct > rMaxAddPct THEN
                rAddPct := rMaxAddPct;
            END_IF;
        END_IF;
        bOk := TRUE;
        FC_DL_TextileDyeRecipeCorrection := bOk;
END_FUNCTION
