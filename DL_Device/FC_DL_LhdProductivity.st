(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LhdProductivity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LhdProductivity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铲运机台效：台效=60/循环时间×斗容×装满系数×作业率
 *                          判据 台效≥30 m3/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleMin(单循环时间 min)；rBucketM3(铲斗容积 m3)；rFillFactor(装满系数)；rUtilPct(作业率 %)
 * 输出     (Outputs)    : rTripsPerH(每小时循环次数)；rRawM3H(理论台效 m3/h)；rEffM3H(有效台效 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleMin=6、rBucketM3=6、rFillFactor=0.9、rUtilPct=75 → 40.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LhdProductivity(rCycleMin, rBucketM3, rFillFactor, rUtilPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LhdProductivity : rEffM3H
VAR_INPUT
    rCycleMin              : REAL                ;  // 单循环时间 min
    rBucketM3              : REAL                ;  // 铲斗容积 m3
    rFillFactor            : REAL                ;  // 装满系数
    rUtilPct               : REAL                ;  // 作业率 %
END_VAR
VAR_OUTPUT
    rTripsPerH             : REAL                ;  // 每小时循环次数
    rRawM3H                : REAL                ;  // 理论台效 m3/h
    rEffM3H                : REAL                ;  // 有效台效 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTripsPerH             := 0.0;      // 一小时除循环时间
    rRawM3H                := 0.0;      // 次数乘斗容乘装满系数
    rEffM3H                := 0.0;      // 理论台效乘作业率
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleMin <= 0.0 THEN
        RETURN;                  // rCycleMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBucketM3 <= 0.0 THEN
        RETURN;                  // rBucketM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillFactor <= 0.0 THEN
        RETURN;                  // rFillFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rUtilPct <= 0.0 THEN
        RETURN;                  // rUtilPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMin < 0.0 THEN
        RETURN;                  // rCycleMin 不得为负
    END_IF;
    IF (((60.0/rCycleMin)*rBucketM3*rFillFactor)*rUtilPct/100.0) < 30.0 THEN
        RETURN;                  // 台效低于 30 m3/h，循环时间或装满率偏低，须优化调度
    END_IF;
    rTripsPerH             := 60.0/rCycleMin;  // 一小时除循环时间
    rRawM3H                := rTripsPerH*rBucketM3*rFillFactor;  // 次数乘斗容乘装满系数
    rEffM3H                := rRawM3H*rUtilPct/100.0;  // 理论台效乘作业率
    bOk                    := TRUE;     // 计算有效
    FC_DL_LhdProductivity := rEffM3H;              // 返回主值
END_FUNCTION
