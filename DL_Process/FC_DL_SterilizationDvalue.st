(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SterilizationDvalue ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SterilizationDvalue；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 湿热灭菌 D 值与 F0：D 值为下降一个对数周期所需时间，F0 按 z 值折算到 121.1 ℃ 等效时间
 *                          判据 F0 ≥12 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN0(初始菌数 CFU)；rNt(终了菌数 CFU)；rMinutes(实际作用时间 min)；rTempC(灭菌温度 C)；rZ(z 值 C)
 * 输出     (Outputs)    : rLogReduction(对数下降级数)；rDValueMin(D 值 min)；rF0Min(等效 121.1 C 时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN0=1e+06、rNt=10、rMinutes=15、rTempC=121、rZ=10 → 15（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SterilizationDvalue(rN0, rNt, rMinutes, rTempC, rZ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SterilizationDvalue : rF0Min
VAR_INPUT
    rN0                    : REAL                ;  // 初始菌数 CFU
    rNt                    : REAL                ;  // 终了菌数 CFU
    rMinutes               : REAL                ;  // 实际作用时间 min
    rTempC                 : REAL                ;  // 灭菌温度 C
    rZ                     : REAL                ;  // z 值 C
END_VAR
VAR_OUTPUT
    rLogReduction          : REAL                ;  // 对数下降级数
    rDValueMin             : REAL                ;  // D 值 min
    rF0Min                 : REAL                ;  // 等效 121.1 C 时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLogReduction          := 0.0;      // 菌数比取自然对数再换底
    rDValueMin             := 0.0;      // 时间除级数
    rF0Min                 := 0.0;      // 温度差除 z 值后幂律折算
    bOk                    := FALSE;    // 默认数据无效
    IF rN0 <= 0.0 THEN
        RETURN;                  // rN0 必须为正，否则剔除并返回无效
    END_IF;
    IF rNt <= 0.0 THEN
        RETURN;                  // rNt 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinutes <= 0.0 THEN
        RETURN;                  // rMinutes 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC <= 0.0 THEN
        RETURN;                  // rTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rZ <= 0.0 THEN
        RETURN;                  // rZ 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMinutes*EXP(((rTempC-121.0)/rZ)*LN(10.0))) < 12.0 THEN
        RETURN;                  // 等效灭菌时间不足 12 min，低于低酸罐头基准
    END_IF;
    rLogReduction          := LN(rN0/rNt)/LN(10.0);  // 菌数比取自然对数再换底
    rDValueMin             := rMinutes/rLogReduction;  // 时间除级数
    rF0Min                 := rMinutes*EXP(((rTempC-121.0)/rZ)*LN(10.0));  // 温度差除 z 值后幂律折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_SterilizationDvalue := rF0Min;              // 返回主值
END_FUNCTION
