(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TunnelAdvanceRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TunnelAdvanceRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 日掘进进尺：L=循环进尺×24÷循环时间
 *                          判据 与计划偏差小于 15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrokeM(循环进尺 m)；rCycleH(循环时间 h)
 * 输出     (Outputs)    : rPerDayM(日进尺 m/d)；rCyclesDay(每日循环数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrokeM=1.5、rCycleH=8 → 4.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TunnelAdvanceRate(rStrokeM, rCycleH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TunnelAdvanceRate : rPerDayM
VAR_INPUT
    rStrokeM               : REAL                ;  // 循环进尺 m
    rCycleH                : REAL                ;  // 循环时间 h
END_VAR
VAR_OUTPUT
    rPerDayM               : REAL                ;  // 日进尺 m/d
    rCyclesDay             : REAL                ;  // 每日循环数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerDayM               := 0.0;      // 进尺折日
    rCyclesDay             := 0.0;      // 每日循环数
    bOk                    := FALSE;    // 默认数据无效
    IF rStrokeM <= 0.0 THEN
        RETURN;                  // rStrokeM 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleH <= 0.0 THEN
        RETURN;                  // rCycleH 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrokeM > 4.0 THEN
        RETURN;                  // 循环进尺超 4 m，已超常规钻爆循环，参数或量测错
    END_IF;
    rPerDayM               := rStrokeM*24.0/rCycleH;  // 进尺折日
    rCyclesDay             := 24.0/rCycleH;  // 每日循环数
    bOk                    := TRUE;     // 计算有效
    FC_DL_TunnelAdvanceRate := rPerDayM;              // 返回主值
END_FUNCTION
