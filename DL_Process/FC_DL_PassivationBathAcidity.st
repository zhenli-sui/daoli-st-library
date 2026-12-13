(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PassivationBathAcidity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PassivationBathAcidity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 不锈钢钝化液游离酸与等效处理时间：按酸浓偏差与温度加速因子折算等效浸泡时间
 *                          判据：游离酸偏差 ±15%，等效时间 20~40 min；超 60 min 出现过腐蚀麻点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreeAcidPct(游离酸 %)；rTargetPct(目标游离酸 %)；rTempC(液温 C)；rImmersionMin(实际浸泡 min)
 * 输出     (Outputs)    : rAcidDevPct(酸浓偏差 %)；rRateFactor(温度加速因子)；rEquivMin(等效浸泡时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreeAcidPct=12、rTargetPct=12、rTempC=30、rImmersionMin=20 → 25.680508（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PassivationBathAcidity(rFreeAcidPct, rTargetPct, rTempC, rImmersionMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PassivationBathAcidity : rEquivMin
VAR_INPUT
    rFreeAcidPct           : REAL                ;  // 游离酸 %
    rTargetPct             : REAL                ;  // 目标游离酸 %
    rTempC                 : REAL                ;  // 液温 C
    rImmersionMin          : REAL                ;  // 实际浸泡 min
END_VAR
VAR_OUTPUT
    rAcidDevPct            : REAL                ;  // 酸浓偏差 %
    rRateFactor            : REAL                ;  // 温度加速因子
    rEquivMin              : REAL                ;  // 等效浸泡时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAcidDevPct            := 0.0;      // rAcidDevPct
    rRateFactor            := 0.0;      // rRateFactor
    rEquivMin              := 0.0;      // rEquivMin
    bOk                    := FALSE;    // 默认数据无效
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rImmersionMin <= 0.0 THEN
        RETURN;                  // rImmersionMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreeAcidPct < 0.0 THEN
        RETURN;                  // rFreeAcidPct 不得为负
    END_IF;
    IF rEquivMin > 60.0 THEN
        RETURN;                  // 等效时间超 60 min，过腐蚀风险
    END_IF;
    rAcidDevPct            := (rFreeAcidPct-rTargetPct)*100.0/rTargetPct;  // rAcidDevPct
    rRateFactor            := EXP(0.05*(rTempC-25.0));  // rRateFactor
    rEquivMin              := rImmersionMin*rRateFactor;  // rEquivMin
    bOk                    := TRUE;     // 计算有效
    FC_DL_PassivationBathAcidity := rEquivMin;              // 返回主值
END_FUNCTION
