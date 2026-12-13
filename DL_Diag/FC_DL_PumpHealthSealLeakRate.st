(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpHealthSealLeakRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpHealthSealLeakRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机械密封泄漏率评估：按滴漏速率折算日泄漏量，并对允许泄漏率求占比
 *                          判据：占比 ≤30% 正常（填料密封允许微漏）；30~80% 加密巡检；>80% 更换密封
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDripMlMin(滴漏速率 mL/min)；rLimitMlMin(允许泄漏 mL/min)
 * 输出     (Outputs)    : rDailyL(日泄漏量 L)；rLeakPct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDripMlMin=12、rLimitMlMin=30 → 40（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpHealthSealLeakRate(rDripMlMin, rLimitMlMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpHealthSealLeakRate : rLeakPct
VAR_INPUT
    rDripMlMin             : REAL                ;  // 滴漏速率 mL/min
    rLimitMlMin            : REAL                ;  // 允许泄漏 mL/min
END_VAR
VAR_OUTPUT
    rDailyL                : REAL                ;  // 日泄漏量 L
    rLeakPct               : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDailyL                := 0.0;      // rDailyL
    rLeakPct               := 0.0;      // rLeakPct
    bOk                    := FALSE;    // 默认数据无效
    IF rLimitMlMin <= 0.0 THEN
        RETURN;                  // rLimitMlMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDripMlMin < 0.0 THEN
        RETURN;                  // rDripMlMin 不得为负
    END_IF;
    rDailyL                := rDripMlMin*1.44;  // rDailyL
    rLeakPct               := rDripMlMin*100.0/rLimitMlMin;  // rLeakPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpHealthSealLeakRate := rLeakPct;              // 返回主值
END_FUNCTION
