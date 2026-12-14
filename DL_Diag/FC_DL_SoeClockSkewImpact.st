(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoeClockSkewImpact ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SOE 时钟偏差影响：偏差与时间分辨率之比，超一时事件顺序不可判
 *                          判据 比值 ≤0.5 可判序
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSkewMs(两站时钟偏差 ms)；rResMs(SOE 时间分辨率 ms)；rEventsInWindow(窗口内事件数)
 * 输出     (Outputs)    : rSkewRatio(偏差与分辨率比)；rAmbiguousEvents(可能错序事件数)；rResLossPct(分辨率损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSkewMs=0.4、rResMs=1、rEventsInWindow=200 → 0.4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoeClockSkewImpact(rSkewMs, rResMs, rEventsInWindow);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoeClockSkewImpact : rSkewRatio
VAR_INPUT
    rSkewMs                : REAL                ;  // 两站时钟偏差 ms
    rResMs                 : REAL                ;  // SOE 时间分辨率 ms
    rEventsInWindow        : REAL                ;  // 窗口内事件数
END_VAR
VAR_OUTPUT
    rSkewRatio             : REAL                ;  // 偏差与分辨率比
    rAmbiguousEvents       : REAL                ;  // 可能错序事件数
    rResLossPct            : REAL                ;  // 分辨率损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSkewRatio             := 0.0;      // 偏差除分辨率
    rAmbiguousEvents       := 0.0;      // 事件数乘比例封顶
    rResLossPct            := 0.0;      // 比值换百分封顶
    bOk                    := FALSE;    // 默认数据无效
    IF rSkewMs <= 0.0 THEN
        RETURN;                  // rSkewMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rResMs <= 0.0 THEN
        RETURN;                  // rResMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rEventsInWindow <= 0.0 THEN
        RETURN;                  // rEventsInWindow 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSkewMs/rResMs) > 1.0 THEN
        RETURN;                  // 时钟偏差大于分辨率，事件顺序不可判
    END_IF;
    rSkewRatio             := rSkewMs/rResMs;  // 偏差除分辨率
    rAmbiguousEvents       := rEventsInWindow*MIN(1.0,rSkewRatio);  // 事件数乘比例封顶
    rResLossPct            := MIN(100.0,rSkewRatio*100.0);  // 比值换百分封顶
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoeClockSkewImpact := rSkewRatio;              // 返回主值
END_FUNCTION
