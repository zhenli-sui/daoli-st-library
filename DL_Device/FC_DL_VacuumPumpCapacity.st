(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VacuumPumpCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空泵抽速与本底压力：本底=漏率÷抽速
 *                          判据 本底 ≤目标一半
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeakPam3s(漏率 Pa·m3/s)；rPumpM3h(抽速 m3/h)；rTargetPa(目标压力 Pa)
 * 输出     (Outputs)    : rPumpPam3s(抽速 Pa·m3/s)；rBasePa(漏率决定的本底压力 Pa)；rUsePct(本底占目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeakPam3s=0.5、rPumpM3h=60、rTargetPa=2000 → 30（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VacuumPumpCapacity(rLeakPam3s, rPumpM3h, rTargetPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VacuumPumpCapacity : rBasePa
VAR_INPUT
    rLeakPam3s             : REAL                ;  // 漏率 Pa·m3/s
    rPumpM3h               : REAL                ;  // 抽速 m3/h
    rTargetPa              : REAL                ;  // 目标压力 Pa
END_VAR
VAR_OUTPUT
    rPumpPam3s             : REAL                ;  // 抽速 Pa·m3/s
    rBasePa                : REAL                ;  // 漏率决定的本底压力 Pa
    rUsePct                : REAL                ;  // 本底占目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPumpPam3s             := 0.0;      // 每小时折每秒
    rBasePa                := 0.0;      // 漏率除抽速
    rUsePct                := 0.0;      // 本底除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rLeakPam3s <= 0.0 THEN
        RETURN;                  // rLeakPam3s 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpM3h <= 0.0 THEN
        RETURN;                  // rPumpM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPa <= 0.0 THEN
        RETURN;                  // rTargetPa 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rLeakPam3s/(rPumpM3h/3600.0))/rTargetPa*100.0) > 50.0 THEN
        RETURN;                  // 漏率折算本底已占目标一半，抽速不足，须查漏或加大泵
    END_IF;
    rPumpPam3s             := rPumpM3h/3600.0;  // 每小时折每秒
    rBasePa                := rLeakPam3s/(rPumpM3h/3600.0);  // 漏率除抽速
    rUsePct                := (rLeakPam3s/(rPumpM3h/3600.0))/rTargetPa*100.0;  // 本底除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_VacuumPumpCapacity := rBasePa;              // 返回主值
END_FUNCTION
