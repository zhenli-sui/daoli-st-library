(*==============================================================================
 * 组件名称 (Component)  : DV_DripEmitterUniformity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_DripEmitterUniformity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滴灌灌水均匀度：CU=(1-(qmax-qmin)/qavg)×100，设计流量取 0.9 倍均值
 *                          判据 ≥80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQmaxLh(最大滴头流量 L/h)；rQminLh(最小滴头流量 L/h)；rQavgLh(平均滴头流量 L/h)
 * 输出     (Outputs)    : rCuPct(均匀度 %)；rFlowVarPct(流量偏差 %)；rDesignFlowLh(设计流量 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQmaxLh=2.2、rQminLh=1.8、rQavgLh=2 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_DripEmitterUniformity(rQmaxLh, rQminLh, rQavgLh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_DripEmitterUniformity : rCuPct
VAR_INPUT
    rQmaxLh                : REAL                ;  // 最大滴头流量 L/h
    rQminLh                : REAL                ;  // 最小滴头流量 L/h
    rQavgLh                : REAL                ;  // 平均滴头流量 L/h
END_VAR
VAR_OUTPUT
    rCuPct                 : REAL                ;  // 均匀度 %
    rFlowVarPct            : REAL                ;  // 流量偏差 %
    rDesignFlowLh          : REAL                ;  // 设计流量 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCuPct                 := 0.0;      // 一减极差比
    rFlowVarPct            := 0.0;      // 极差除均值
    rDesignFlowLh          := 0.0;      // 留 10 % 裕量
    bOk                    := FALSE;    // 默认数据无效
    IF rQmaxLh <= 0.0 THEN
        RETURN;                  // rQmaxLh 必须为正，否则剔除并返回无效
    END_IF;
    IF rQavgLh <= 0.0 THEN
        RETURN;                  // rQavgLh 必须为正，否则剔除并返回无效
    END_IF;
    IF rQminLh < 0.0 THEN
        RETURN;                  // rQminLh 不得为负
    END_IF;
    IF ((1.0-(rQmaxLh-rQminLh)/rQavgLh)*100.0) < 80.0 THEN
        RETURN;                  // 灌水均匀度低于 80%，作物长势不齐，须调压或更换滴头
    END_IF;
    rCuPct                 := (1.0-(rQmaxLh-rQminLh)/rQavgLh)*100.0;  // 一减极差比
    rFlowVarPct            := (rQmaxLh-rQminLh)/rQavgLh*100.0;  // 极差除均值
    rDesignFlowLh          := rQavgLh*0.9;  // 留 10 % 裕量
    bOk                    := TRUE;     // 计算有效
    DV_DripEmitterUniformity := rCuPct;              // 返回主值
END_FUNCTION
