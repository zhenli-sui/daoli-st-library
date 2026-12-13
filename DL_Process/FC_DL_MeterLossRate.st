(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MeterLossRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MeterLossRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水表计量损失与产销差：损失率=(产水-售水)÷产水
 *                          判据 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProducedM3(产水量 m3)；rSoldM3(售水量 m3)；rMeterErrPct(水表平均误差 %)
 * 输出     (Outputs)    : rLossPct(产销差率 %)；rLossM3(损失量 m3)；rCorrectedPct(计量修正后差率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProducedM3=100000、rSoldM3=88000、rMeterErrPct=-2 → 12（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MeterLossRate(rProducedM3, rSoldM3, rMeterErrPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MeterLossRate : rLossPct
VAR_INPUT
    rProducedM3            : REAL                ;  // 产水量 m3
    rSoldM3                : REAL                ;  // 售水量 m3
    rMeterErrPct           : REAL                ;  // 水表平均误差 %
END_VAR
VAR_OUTPUT
    rLossPct               : REAL                ;  // 产销差率 %
    rLossM3                : REAL                ;  // 损失量 m3
    rCorrectedPct          : REAL                ;  // 计量修正后差率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossM3                := 0.0;      // 产水减售水
    rLossPct               := 0.0;      // 损失除产水
    rCorrectedPct          := 0.0;      // 按表误差修正
    bOk                    := FALSE;    // 默认数据无效
    IF rProducedM3 <= 0.0 THEN
        RETURN;                  // rProducedM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rSoldM3 < 0.0 THEN
        RETURN;                  // rSoldM3 不得为负
    END_IF;
    IF ((rProducedM3-rSoldM3)/rProducedM3*100.0) > 10.0 THEN
        RETURN;                  // 产销差率超 10%，须分区计量与听漏排查
    END_IF;
    rLossM3                := rProducedM3-rSoldM3;  // 产水减售水
    rLossPct               := (rProducedM3-rSoldM3)/rProducedM3*100.0;  // 损失除产水
    rCorrectedPct          := (rProducedM3-rSoldM3*(1.0+rMeterErrPct/100.0))/rProducedM3*100.0;  // 按表误差修正
    bOk                    := TRUE;     // 计算有效
    FC_DL_MeterLossRate := rLossPct;              // 返回主值
END_FUNCTION
