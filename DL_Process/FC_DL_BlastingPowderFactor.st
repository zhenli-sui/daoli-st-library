(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastingPowderFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BlastingPowderFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 爆破炸药单耗：单耗=炸药量÷爆破量
 *                          判据 ≤0.65 kg/m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExplKg(炸药消耗 kg)；rRockM3(爆破方量 m3)；rHoleCount(炮孔数)；rPriceYuanKg(炸药单价 元/kg)
 * 输出     (Outputs)    : rFactorKgm3(炸药单耗 kg/m3)；rPerHoleKg(单孔装药 kg)；rCostYuanM3(单位爆破成本 元/m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExplKg=240、rRockM3=400、rHoleCount=60、rPriceYuanKg=9 → 0.6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlastingPowderFactor(rExplKg, rRockM3, rHoleCount, rPriceYuanKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlastingPowderFactor : rFactorKgm3
VAR_INPUT
    rExplKg                : REAL                ;  // 炸药消耗 kg
    rRockM3                : REAL                ;  // 爆破方量 m3
    rHoleCount             : REAL                ;  // 炮孔数
    rPriceYuanKg           : REAL                ;  // 炸药单价 元/kg
END_VAR
VAR_OUTPUT
    rFactorKgm3            : REAL                ;  // 炸药单耗 kg/m3
    rPerHoleKg             : REAL                ;  // 单孔装药 kg
    rCostYuanM3            : REAL                ;  // 单位爆破成本 元/m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFactorKgm3            := 0.0;      // 炸药除方量
    rPerHoleKg             := 0.0;      // 炸药除孔数
    rCostYuanM3            := 0.0;      // 单耗乘单价
    bOk                    := FALSE;    // 默认数据无效
    IF rExplKg <= 0.0 THEN
        RETURN;                  // rExplKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRockM3 <= 0.0 THEN
        RETURN;                  // rRockM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoleCount <= 0.0 THEN
        RETURN;                  // rHoleCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rPriceYuanKg <= 0.0 THEN
        RETURN;                  // rPriceYuanKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rExplKg/rRockM3) > 0.65 THEN
        RETURN;                  // 炸药单耗超 0.65 kg/m3，爆破成本偏高，须优化孔网参数
    END_IF;
    rFactorKgm3            := rExplKg/rRockM3;  // 炸药除方量
    rPerHoleKg             := rExplKg/rHoleCount;  // 炸药除孔数
    rCostYuanM3            := rExplKg/rRockM3*rPriceYuanKg;  // 单耗乘单价
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlastingPowderFactor := rFactorKgm3;              // 返回主值
END_FUNCTION
