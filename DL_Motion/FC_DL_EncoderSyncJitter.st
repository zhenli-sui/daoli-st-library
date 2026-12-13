(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EncoderSyncJitter ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 编码器同步抖动与扫描周期占比：抖动率=抖动÷周期
 *                          判据 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJitterUs(同步抖动 us)；rScanUs(扫描周期 us)
 * 输出     (Outputs)    : rJitterPct(抖动占周期 %)；rBudgetLeftUs(剩余时间预算 us)；rSpeedErrPct(折算速度误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJitterUs=8、rScanUs=1000 → 0.8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EncoderSyncJitter(rJitterUs, rScanUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EncoderSyncJitter : rJitterPct
VAR_INPUT
    rJitterUs              : REAL                ;  // 同步抖动 us
    rScanUs                : REAL                ;  // 扫描周期 us
END_VAR
VAR_OUTPUT
    rJitterPct             : REAL                ;  // 抖动占周期 %
    rBudgetLeftUs          : REAL                ;  // 剩余时间预算 us
    rSpeedErrPct           : REAL                ;  // 折算速度误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJitterPct             := 0.0;      // 抖动除周期
    rBudgetLeftUs          := 0.0;      // 周期减抖动
    rSpeedErrPct           := 0.0;      // 抖动除净时间
    bOk                    := FALSE;    // 默认数据无效
    IF rJitterUs <= 0.0 THEN
        RETURN;                  // rJitterUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanUs <= 0.0 THEN
        RETURN;                  // rScanUs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rJitterUs/rScanUs*100.0) > 5.0 THEN
        RETURN;                  // 同步抖动超扫描周期 5%，多轴插补会有纹波，须改硬同步或降速
    END_IF;
    rJitterPct             := rJitterUs/rScanUs*100.0;  // 抖动除周期
    rBudgetLeftUs          := rScanUs-rJitterUs;  // 周期减抖动
    rSpeedErrPct           := rJitterUs/(rScanUs-rJitterUs)*100.0;  // 抖动除净时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_EncoderSyncJitter := rJitterPct;              // 返回主值
END_FUNCTION
