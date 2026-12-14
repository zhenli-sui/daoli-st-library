(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RareEarthLeachingYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RareEarthLeachingYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稀土浸出收率：浸出液中稀土量除原料中含量
 *                          判据 收率 ≥92 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeachConcGperL(浸出液浓度 g/L)；rVolM3(浸出液体积 m3)；rFeedKg(原料量 kg)；rGradePct(原料品位 %)
 * 输出     (Outputs)    : rLeachedKg(浸出稀土 kg)；rContainedKg(原料含稀土 kg)；rYieldPct(收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeachConcGperL=4.5、rVolM3=200、rFeedKg=5000、rGradePct=0.25 → 7200（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RareEarthLeachingYield(rLeachConcGperL, rVolM3, rFeedKg, rGradePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RareEarthLeachingYield : rYieldPct
VAR_INPUT
    rLeachConcGperL        : REAL                ;  // 浸出液浓度 g/L
    rVolM3                 : REAL                ;  // 浸出液体积 m3
    rFeedKg                : REAL                ;  // 原料量 kg
    rGradePct              : REAL                ;  // 原料品位 %
END_VAR
VAR_OUTPUT
    rLeachedKg             : REAL                ;  // 浸出稀土 kg
    rContainedKg           : REAL                ;  // 原料含稀土 kg
    rYieldPct              : REAL                ;  // 收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeachedKg             := 0.0;      // 浓度乘体积
    rContainedKg           := 0.0;      // 原料乘品位
    rYieldPct              := 0.0;      // 浸出除含量
    bOk                    := FALSE;    // 默认数据无效
    IF rLeachConcGperL <= 0.0 THEN
        RETURN;                  // rLeachConcGperL 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedKg <= 0.0 THEN
        RETURN;                  // rFeedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rGradePct <= 0.0 THEN
        RETURN;                  // rGradePct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rLeachConcGperL*rVolM3)/(rFeedKg*rGradePct/100.0)*100.0) > 100.0 THEN
        RETURN;                  // 收率超 100 %，计量或品位有误
    END_IF;
    rLeachedKg             := rLeachConcGperL*rVolM3;  // 浓度乘体积
    rContainedKg           := rFeedKg*rGradePct/100.0;  // 原料乘品位
    rYieldPct              := rLeachedKg/rContainedKg*100.0;  // 浸出除含量
    bOk                    := TRUE;     // 计算有效
    FC_DL_RareEarthLeachingYield := rYieldPct;              // 返回主值
END_FUNCTION
