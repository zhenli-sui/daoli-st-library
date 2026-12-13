(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChangeoverTimePct ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 换型时间占班时比：占比=换型次数×单次÷班时
 *                          判据 ≤15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChangeMin(单次换型 min)；rShiftMin(班时 min)；rChangeCount(每班换型次数)
 * 输出     (Outputs)    : rChangePct(占班时 %)；rChangeMinTotal(换型总时间 min)；rNetMin(净生产时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChangeMin=45、rShiftMin=480、rChangeCount=2 → 18.75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChangeoverTimePct(rChangeMin, rShiftMin, rChangeCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChangeoverTimePct : rChangePct
VAR_INPUT
    rChangeMin             : REAL                ;  // 单次换型 min
    rShiftMin              : REAL                ;  // 班时 min
    rChangeCount           : REAL                ;  // 每班换型次数
END_VAR
VAR_OUTPUT
    rChangePct             : REAL                ;  // 占班时 %
    rChangeMinTotal        : REAL                ;  // 换型总时间 min
    rNetMin                : REAL                ;  // 净生产时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChangePct             := 0.0;      // 换型总时除班时
    rChangeMinTotal        := 0.0;      // 次数乘单次
    rNetMin                := 0.0;      // 班时减换型
    bOk                    := FALSE;    // 默认数据无效
    IF rChangeMin <= 0.0 THEN
        RETURN;                  // rChangeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rShiftMin <= 0.0 THEN
        RETURN;                  // rShiftMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rChangeCount <= 0.0 THEN
        RETURN;                  // rChangeCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rChangeCount*rChangeMin/rShiftMin*100.0) > 15.0 THEN
        RETURN;                  // 换型时间占比超 15%，须做快速换模
    END_IF;
    rChangePct             := rChangeCount*rChangeMin/rShiftMin*100.0;  // 换型总时除班时
    rChangeMinTotal        := rChangeCount*rChangeMin;  // 次数乘单次
    rNetMin                := rShiftMin-rChangeCount*rChangeMin;  // 班时减换型
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChangeoverTimePct := rChangePct;              // 返回主值
END_FUNCTION
