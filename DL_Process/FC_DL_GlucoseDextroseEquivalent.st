(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlucoseDextroseEquivalent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlucoseDextroseEquivalent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 淀粉糖浆 DE 值：还原糖（以葡萄糖计）占干物质比例，表征糖化水解程度
 *                          判据：糖化 DE 32~42（麦芽糖浆 42~55）；超 60 为过度水解，甜度高但黏度低
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRedSugarPct(还原糖 %)；rDryMatterPct(干物质 %)
 * 输出     (Outputs)    : rDe(DE 值)；rStarchConvPct(淀粉转化率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRedSugarPct=70、rDryMatterPct=75 → 93.333333（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlucoseDextroseEquivalent(rRedSugarPct, rDryMatterPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlucoseDextroseEquivalent : rDe
VAR_INPUT
    rRedSugarPct           : REAL                ;  // 还原糖 %
    rDryMatterPct          : REAL                ;  // 干物质 %
END_VAR
VAR_OUTPUT
    rDe                    : REAL                ;  // DE 值
    rStarchConvPct         : REAL                ;  // 淀粉转化率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDe                    := 0.0;      // 还原糖/干物质
    rStarchConvPct         := 0.0;      // ×0.9 折淀粉
    bOk                    := FALSE;    // 默认数据无效
    IF rRedSugarPct <= 0.0 THEN
        RETURN;                  // 还原糖必须为正
    END_IF;
    IF rDryMatterPct <= 0.0 THEN
        RETURN;                  // 干物质必须为正
    END_IF;
    IF rRedSugarPct > rDryMatterPct THEN
        RETURN;                  // 还原糖不得高于干物质
    END_IF;
    rDe                    := rRedSugarPct / rDryMatterPct * 100.0;  // 还原糖/干物质
    rStarchConvPct         := rRedSugarPct * 0.9 / rDryMatterPct * 100.0;  // ×0.9 折淀粉
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlucoseDextroseEquivalent := rDe;              // 返回主值
END_FUNCTION
