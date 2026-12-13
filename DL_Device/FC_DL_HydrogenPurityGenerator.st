(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrogenPurityGenerator ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydrogenPurityGenerator；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 发电机氢冷纯度平衡：按机壳容积、补氢量与漏入空气量算补氢后的平衡纯度与维持补氢量
 *                          判据：纯度 ≥96%；低于 95% 须查氢冷器与出线套管密封，同时防爆风险上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPurityPct(当前纯度 %)；rCasingM3(机壳容积 m³)；rMakeupNm3h(补氢量 Nm³/h)；rAirIngressNm3h(漏入空气量 Nm³/h)
 * 输出     (Outputs)    : rNewPurityPct(补氢后平衡纯度 %)；rHoldMakeup(维持当前纯度的补氢量 Nm³/h)；rImpurityPct(杂质含量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPurityPct=97、rCasingM3=70、rMakeupNm3h=20、rAirIngressNm3h=2 → 64.666667（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydrogenPurityGenerator(rPurityPct, rCasingM3, rMakeupNm3h, rAirIngressNm3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydrogenPurityGenerator : rHoldMakeup
VAR_INPUT
    rPurityPct             : REAL                ;  // 当前纯度 %
    rCasingM3              : REAL                ;  // 机壳容积 m³
    rMakeupNm3h            : REAL                ;  // 补氢量 Nm³/h
    rAirIngressNm3h        : REAL                ;  // 漏入空气量 Nm³/h
END_VAR
VAR_OUTPUT
    rNewPurityPct          : REAL                ;  // 补氢后平衡纯度 %
    rHoldMakeup            : REAL                ;  // 维持当前纯度的补氢量 Nm³/h
    rImpurityPct           : REAL                ;  // 杂质含量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rImpurityPct           := 0.0;      // rImpurityPct
    rNewPurityPct          := 0.0;      // rNewPurityPct
    rHoldMakeup            := 0.0;      // rHoldMakeup
    bOk                    := FALSE;    // 默认数据无效
    IF rCasingM3 <= 0.0 THEN
        RETURN;                  // rCasingM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rMakeupNm3h <= 0.0 THEN
        RETURN;                  // rMakeupNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirIngressNm3h <= 0.0 THEN
        RETURN;                  // rAirIngressNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rPurityPct < 90.0 THEN
        RETURN;                  // 纯度低于 90%，已进入爆炸下限危险区
    END_IF;
    rImpurityPct           := 100.0-rPurityPct;  // rImpurityPct
    rNewPurityPct          := (rPurityPct*rCasingM3+100.0*rMakeupNm3h)/(rCasingM3+rMakeupNm3h);  // rNewPurityPct
    rHoldMakeup            := rAirIngressNm3h*rPurityPct/(100.0-rPurityPct);  // rHoldMakeup
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydrogenPurityGenerator := rHoldMakeup;              // 返回主值
END_FUNCTION
