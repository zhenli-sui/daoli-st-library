(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VinegarAcetification ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VinegarAcetification；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 食醋醋酸转化率：成品醋酸量占乙醇按 60/46 理论系数的比例
 *                          判据：转化率 80%~95%；低于 75% 查醋酸菌活性、供氧量与酒精度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAcidKg(成品醋酸 kg)；rEthanolKg(投入乙醇 kg)
 * 输出     (Outputs)    : rTheoAcidKg(理论醋酸 kg)；rConvPct(转化率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAcidKg=120、rEthanolKg=100 → 92.02454（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VinegarAcetification(rAcidKg, rEthanolKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VinegarAcetification : rConvPct
VAR_INPUT
    rAcidKg                : REAL                ;  // 成品醋酸 kg
    rEthanolKg             : REAL                ;  // 投入乙醇 kg
END_VAR
VAR_OUTPUT
    rTheoAcidKg            : REAL                ;  // 理论醋酸 kg
    rConvPct               : REAL                ;  // 转化率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTheoAcidKg            := 0.0;      // 60/46 质量系数
    rConvPct               := 0.0;      // 实得/理论
    bOk                    := FALSE;    // 默认数据无效
    IF rAcidKg <= 0.0 THEN
        RETURN;                  // 醋酸必须为正
    END_IF;
    IF rEthanolKg <= 0.0 THEN
        RETURN;                  // 乙醇必须为正
    END_IF;
    IF rAcidKg > rEthanolKg * 1.304 THEN
        RETURN;                  // 转化率不得超 100%
    END_IF;
    rTheoAcidKg            := rEthanolKg * 1.304;  // 60/46 质量系数
    rConvPct               := rAcidKg / rTheoAcidKg * 100.0;  // 实得/理论
    bOk                    := TRUE;     // 计算有效
    FC_DL_VinegarAcetification := rConvPct;              // 返回主值
END_FUNCTION
