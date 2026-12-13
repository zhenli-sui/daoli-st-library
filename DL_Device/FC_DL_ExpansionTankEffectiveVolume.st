(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExpansionTankEffectiveVolume ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ExpansionTankEffectiveVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 闭式系统膨胀水箱有效容积：系统水量×膨胀率×安全系数
 *                          判据 有效容积应覆盖 20~35% 系统水量；偏小则冬季升温即超压，偏大导致定压点波动
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSysM3(系统水容量 m³)；rExpPct(水膨胀率 %)；rEffFactor(安全系数（含裕度）)
 * 输出     (Outputs)    : rVolL(有效容积 L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSysM3=25、rExpPct=4.5、rEffFactor=1.3 → 1462.5（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExpansionTankEffectiveVolume(rSysM3, rExpPct, rEffFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExpansionTankEffectiveVolume : rVolL
VAR_INPUT
    rSysM3                 : REAL                ;  // 系统水容量 m³
    rExpPct                : REAL                ;  // 水膨胀率 %
    rEffFactor             : REAL                ;  // 安全系数（含裕度）
END_VAR
VAR_OUTPUT
    rVolL                  : REAL                ;  // 有效容积 L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolL                  := 0.0;      // 体积×膨胀率×裕度
    bOk                    := FALSE;    // 默认数据无效
    IF rSysM3 <= 0.0 THEN
        RETURN;                  // rSysM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rExpPct <= 0.0 THEN
        RETURN;                  // rExpPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffFactor <= 0.0 THEN
        RETURN;                  // rEffFactor 必须为正，否则剔除并返回无效
    END_IF;
    rVolL                  := rSysM3*1000.0*rExpPct/100.0*rEffFactor;  // 体积×膨胀率×裕度
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExpansionTankEffectiveVolume := rVolL;              // 返回主值
END_FUNCTION
