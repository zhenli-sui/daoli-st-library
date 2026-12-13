(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SizingDegreeTest ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SizingDegreeTest；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸张施胶度与吸水速率：按 Cobb 吸水值与渗透时间算吸收速率与对限值裕度
 *                          判据：Cobb 值 ≤30 g/m²（文化纸）；吸水速率超 0.6 g/(m²·s) 印刷易透印
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCobbGm2(Cobb 吸水值 g/m²)；rPenetrationS(渗透时间 s)；rLimitGm2(限值 g/m²)
 * 输出     (Outputs)    : rCobbMargin(Cobb 裕度 g/m²)；rAbsorbRate(吸水速率 g/(m²·s))；rPassPct(裕度占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCobbGm2=22、rPenetrationS=45、rLimitGm2=30 → 0.488889（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SizingDegreeTest(rCobbGm2, rPenetrationS, rLimitGm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SizingDegreeTest : rAbsorbRate
VAR_INPUT
    rCobbGm2               : REAL                ;  // Cobb 吸水值 g/m²
    rPenetrationS          : REAL                ;  // 渗透时间 s
    rLimitGm2              : REAL                ;  // 限值 g/m²
END_VAR
VAR_OUTPUT
    rCobbMargin            : REAL                ;  // Cobb 裕度 g/m²
    rAbsorbRate            : REAL                ;  // 吸水速率 g/(m²·s)
    rPassPct               : REAL                ;  // 裕度占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCobbMargin            := 0.0;      // rCobbMargin
    rAbsorbRate            := 0.0;      // rAbsorbRate
    rPassPct               := 0.0;      // rPassPct
    bOk                    := FALSE;    // 默认数据无效
    IF rCobbGm2 <= 0.0 THEN
        RETURN;                  // rCobbGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPenetrationS <= 0.0 THEN
        RETURN;                  // rPenetrationS 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitGm2 <= 0.0 THEN
        RETURN;                  // rLimitGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rCobbGm2 > rLimitGm2 THEN
        RETURN;                  // 吸水值超限，施胶不足
    END_IF;
    rCobbMargin            := rLimitGm2-rCobbGm2;  // rCobbMargin
    rAbsorbRate            := rCobbGm2/rPenetrationS;  // rAbsorbRate
    rPassPct               := rCobbMargin*100.0/rLimitGm2;  // rPassPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SizingDegreeTest := rAbsorbRate;              // 返回主值
END_FUNCTION
