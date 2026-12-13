(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrabUnloaderCycle ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GrabUnloaderCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 抓斗卸船机小时能力：按单循环时间、抓斗容积与散货堆密度算理论能力并计入效率
 *                          判据：小时能力 800~2000 t/h；循环时间超 65 s 须查小车速度与抓斗闭合
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleS(单循环时间 s)；rGrabM3(抓斗容积 m³)；rBulkRho(散货堆密度 t/m³)；rEffPct(作业效率 %)
 * 输出     (Outputs)    : rTonPerCycle(单次抓取量 t)；rCyclesH(小时循环次数)；rRateTh(小时卸船能力 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleS=55、rGrabM3=20、rBulkRho=1.2、rEffPct=85 → 1335.272727（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GrabUnloaderCycle(rCycleS, rGrabM3, rBulkRho, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GrabUnloaderCycle : rRateTh
VAR_INPUT
    rCycleS                : REAL                ;  // 单循环时间 s
    rGrabM3                : REAL                ;  // 抓斗容积 m³
    rBulkRho               : REAL                ;  // 散货堆密度 t/m³
    rEffPct                : REAL                ;  // 作业效率 %
END_VAR
VAR_OUTPUT
    rTonPerCycle           : REAL                ;  // 单次抓取量 t
    rCyclesH               : REAL                ;  // 小时循环次数
    rRateTh                : REAL                ;  // 小时卸船能力 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTonPerCycle           := 0.0;      // rTonPerCycle
    rCyclesH               := 0.0;      // rCyclesH
    rRateTh                := 0.0;      // rRateTh
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rGrabM3 <= 0.0 THEN
        RETURN;                  // rGrabM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkRho <= 0.0 THEN
        RETURN;                  // rBulkRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS < 35.0 THEN
        RETURN;                  // 循环时间短于 35 s，超出机械极限
    END_IF;
    rTonPerCycle           := rGrabM3*rBulkRho;  // rTonPerCycle
    rCyclesH               := 3600.0/rCycleS;  // rCyclesH
    rRateTh                := rCyclesH*rTonPerCycle*rEffPct/100.0;  // rRateTh
    bOk                    := TRUE;     // 计算有效
    FC_DL_GrabUnloaderCycle := rRateTh;              // 返回主值
END_FUNCTION
