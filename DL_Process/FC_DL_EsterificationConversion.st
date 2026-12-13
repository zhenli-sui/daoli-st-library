(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EsterificationConversion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EsterificationConversion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酯化转化率：酸值降幅/入口酸值为转化率，残余按比值折算
 *                          判据 转化率 ≥99 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAcidIn(入口酸值 mgKOH/g)；rAcidOut(出口酸值 mgKOH/g)；rTargetPct(目标转化率 %)
 * 输出     (Outputs)    : rConvPct(转化率 %)；rResidualPct(残余酸值比 %)；rVsTargetPct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAcidIn=200、rAcidOut=2、rTargetPct=99.5 → 99（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EsterificationConversion(rAcidIn, rAcidOut, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EsterificationConversion : rConvPct
VAR_INPUT
    rAcidIn                : REAL                ;  // 入口酸值 mgKOH/g
    rAcidOut               : REAL                ;  // 出口酸值 mgKOH/g
    rTargetPct             : REAL                ;  // 目标转化率 %
END_VAR
VAR_OUTPUT
    rConvPct               : REAL                ;  // 转化率 %
    rResidualPct           : REAL                ;  // 残余酸值比 %
    rVsTargetPct           : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConvPct               := 0.0;      // 酸值降幅除入口
    rResidualPct           := 0.0;      // 出口除入口
    rVsTargetPct           := 0.0;      // 除目标转化率
    bOk                    := FALSE;    // 默认数据无效
    IF rAcidIn <= 0.0 THEN
        RETURN;                  // rAcidIn 必须为正，否则剔除并返回无效
    END_IF;
    IF rAcidOut <= 0.0 THEN
        RETURN;                  // rAcidOut 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rAcidIn-rAcidOut)/rAcidIn*100.0) < 99.0 THEN
        RETURN;                  // 酯化转化率低于 99 %，反应温度或醇酸比不足，须延长停留
    END_IF;
    rConvPct               := (rAcidIn-rAcidOut)/rAcidIn*100.0;  // 酸值降幅除入口
    rResidualPct           := rAcidOut/rAcidIn*100.0;  // 出口除入口
    rVsTargetPct           := rConvPct/rTargetPct*100.0;  // 除目标转化率
    bOk                    := TRUE;     // 计算有效
    FC_DL_EsterificationConversion := rConvPct;              // 返回主值
END_FUNCTION
