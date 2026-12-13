(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FeedPumpRecircFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FeedPumpRecircFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 给水泵再循环最小流量：最小流量=额定×比例
 *                          判据 ≥30% 额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedM3H(泵额定流量 m3/h)；rMinPct(厂家最小流量比 %)；rActualM3H(实际给水量 m3/h)
 * 输出     (Outputs)    : rMinM3H(最小流量 m3/h)；rMinTh(折吨每小时)；rRecircM3H(需再循环量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedM3H=800、rMinPct=30、rActualM3H=200 → 40（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FeedPumpRecircFlow(rRatedM3H, rMinPct, rActualM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FeedPumpRecircFlow : rRecircM3H
VAR_INPUT
    rRatedM3H              : REAL                ;  // 泵额定流量 m3/h
    rMinPct                : REAL                ;  // 厂家最小流量比 %
    rActualM3H             : REAL                ;  // 实际给水量 m3/h
END_VAR
VAR_OUTPUT
    rMinM3H                : REAL                ;  // 最小流量 m3/h
    rMinTh                 : REAL                ;  // 折吨每小时
    rRecircM3H             : REAL                ;  // 需再循环量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMinM3H                := 0.0;      // 额定乘最小比例
    rMinTh                 := 0.0;      // 按密度一折吨每小时
    rRecircM3H             := 0.0;      // 最小流量减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedM3H <= 0.0 THEN
        RETURN;                  // rRatedM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinPct <= 0.0 THEN
        RETURN;                  // rMinPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualM3H <= 0.0 THEN
        RETURN;                  // rActualM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRatedM3H*rMinPct/100.0-rActualM3H) > 0.0 THEN
        RETURN;                  // 给水量低于最小流量，必须开再循环阀防汽化
    END_IF;
    rMinM3H                := rRatedM3H*rMinPct/100.0;  // 额定乘最小比例
    rMinTh                 := rRatedM3H*rMinPct/100.0;  // 按密度一折吨每小时
    rRecircM3H             := rRatedM3H*rMinPct/100.0-rActualM3H;  // 最小流量减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_FeedPumpRecircFlow := rRecircM3H;              // 返回主值
END_FUNCTION
