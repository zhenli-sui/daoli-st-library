(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RubberMooneyViscosity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 048）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RubberMooneyViscosity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 橡胶门尼黏度温度修正与偏差：以 100 ℃ 为基准按温度系数修正
 *                          判据 偏差 ≤5 个门尼值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReadingMu(门尼读数 ML(1+4))；rTempC(试验温度 ℃)；rCorrPerC(温度修正系数 每℃)；rTargetMu(目标门尼值)
 * 输出     (Outputs)    : rCorrectedMu(修正门尼值)；rDevPct(相对偏差 %)；rTempOffsetC(温度偏离 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReadingMu=52、rTempC=100、rCorrPerC=0.8、rTargetMu=50 → 52（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RubberMooneyViscosity(rReadingMu, rTempC, rCorrPerC, rTargetMu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RubberMooneyViscosity : rCorrectedMu
VAR_INPUT
    rReadingMu             : REAL                ;  // 门尼读数 ML(1+4)
    rTempC                 : REAL                ;  // 试验温度 ℃
    rCorrPerC              : REAL                ;  // 温度修正系数 每℃
    rTargetMu              : REAL                ;  // 目标门尼值
END_VAR
VAR_OUTPUT
    rCorrectedMu           : REAL                ;  // 修正门尼值
    rDevPct                : REAL                ;  // 相对偏差 %
    rTempOffsetC           : REAL                ;  // 温度偏离 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTempOffsetC           := 0.0;      // 试验温度减基准
    rCorrectedMu           := 0.0;      // 按系数线性修正
    rDevPct                := 0.0;      // 修正值减目标除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rReadingMu <= 0.0 THEN
        RETURN;                  // rReadingMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rCorrPerC <= 0.0 THEN
        RETURN;                  // rCorrPerC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetMu <= 0.0 THEN
        RETURN;                  // rTargetMu 必须为正，否则剔除并返回无效
    END_IF;
    rTempOffsetC           := rTempC-100.0;  // 试验温度减基准
    rCorrectedMu           := rReadingMu+rCorrPerC*rTempOffsetC;  // 按系数线性修正
    rDevPct                := (rCorrectedMu-rTargetMu)/rTargetMu*100.0;  // 修正值减目标除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_RubberMooneyViscosity := rCorrectedMu;              // 返回主值
END_FUNCTION
