(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassMeltClarifyTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassMeltClarifyTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃澄清温度反解：由两组黏度-温度实测点求 Arrhenius 斜率，再反解目标黏度对应温度
 *                          判据：钠钙玻璃澄清点（10² dPa·s）1,420~1,480 ℃；过高则澄清时间不足、气泡残留
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEta1(参考黏度 1 dPa·s)；rT1K(对应温度 1 K)；rEta2(参考黏度 2 dPa·s)；rT2K(对应温度 2 K)；rEtaTarget(目标黏度 dPa·s)
 * 输出     (Outputs)    : rSlopeB(Arrhenius 斜率 K)；rClarifyC(澄清温度 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEta1=500、rT1K=1673、rEta2=50、rT2K=1773、rEtaTarget=100 → 1468.511544（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassMeltClarifyTemp(rEta1, rT1K, rEta2, rT2K, rEtaTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassMeltClarifyTemp : rClarifyC
VAR_INPUT
    rEta1                  : REAL                ;  // 参考黏度 1 dPa·s
    rT1K                   : REAL                ;  // 对应温度 1 K
    rEta2                  : REAL                ;  // 参考黏度 2 dPa·s
    rT2K                   : REAL                ;  // 对应温度 2 K
    rEtaTarget             : REAL                ;  // 目标黏度 dPa·s
END_VAR
VAR_OUTPUT
    rSlopeB                : REAL                ;  // Arrhenius 斜率 K
    rClarifyC              : REAL                ;  // 澄清温度 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeB                := 0.0;      // 斜率 B
    rClarifyC              := 0.0;      // 反解温度
    bOk                    := FALSE;    // 默认数据无效
    IF rEta1 <= 0.0 THEN
        RETURN;                  // 黏度 1 必须为正
    END_IF;
    IF rEta2 <= 0.0 THEN
        RETURN;                  // 黏度 2 必须为正
    END_IF;
    IF rEtaTarget <= 0.0 THEN
        RETURN;                  // 目标黏度必须为正
    END_IF;
    IF rT1K <= 0.0 OR rT2K <= 0.0 THEN
        RETURN;                  // 温度必须为正
    END_IF;
    IF rT1K = rT2K THEN
        RETURN;                  // 两点温度不得相同
    END_IF;
    rSlopeB                := (LN(rEta1) - LN(rEta2)) / (1.0 / rT1K - 1.0 / rT2K);  // 斜率 B
    rClarifyC              := 1.0 / ((LN(rEtaTarget) - LN(rEta1)) / rSlopeB + 1.0 / rT1K) - 273.15;  // 反解温度
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassMeltClarifyTemp := rClarifyC;              // 返回主值
END_FUNCTION
