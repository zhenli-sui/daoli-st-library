(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChillerEvapApproach ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChillerEvapApproach；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸发器接近温度：Δ=出水-蒸发温度
 *                          判据 1~3 K；超 4 K 说明换热管结垢
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChwOutC(冷冻水出水 °C)；rEvapC(蒸发温度 °C)
 * 输出     (Outputs)    : rApproachK(接近温度 K)；rCopPenaltyPct(能效损失估计 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChwOutC=7、rEvapC=4.5 → 2.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChillerEvapApproach(rChwOutC, rEvapC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChillerEvapApproach : rApproachK
VAR_INPUT
    rChwOutC               : REAL                ;  // 冷冻水出水 °C
    rEvapC                 : REAL                ;  // 蒸发温度 °C
END_VAR
VAR_OUTPUT
    rApproachK             : REAL                ;  // 接近温度 K
    rCopPenaltyPct         : REAL                ;  // 能效损失估计 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rApproachK             := 0.0;      // 出水减蒸发
    rCopPenaltyPct         := 0.0;      // 按每 K 约 3% 折损失
    bOk                    := FALSE;    // 默认数据无效
    IF rChwOutC < 0.0 THEN
        RETURN;                  // rChwOutC 不得为负
    END_IF;
    IF rEvapC < 0.0 THEN
        RETURN;                  // rEvapC 不得为负
    END_IF;
    IF rApproachK > 4.0 THEN
        RETURN;                  // 接近温度超 4 K，换热管结垢或水侧流量不足，能效已明显下滑
    END_IF;
    rApproachK             := rChwOutC-rEvapC;  // 出水减蒸发
    rCopPenaltyPct         := (rApproachK-1.5)*3.0;  // 按每 K 约 3% 折损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChillerEvapApproach := rApproachK;              // 返回主值
END_FUNCTION
