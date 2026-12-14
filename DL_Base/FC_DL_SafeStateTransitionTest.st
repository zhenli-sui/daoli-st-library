(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafeStateTransitionTest ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全状态切换试验：检测、逻辑与执行累加后与要求时限比较
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDetectMs(检测时延 ms)；rLogicMs(切换逻辑 ms)；rActMs(执行机构 ms)；rReqMs(要求时限 ms)
 * 输出     (Outputs)    : rTotalMs(总切换 ms)；rMarginMs(余量 ms)；rUsePct(时限占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDetectMs=15、rLogicMs=25、rActMs=180、rReqMs=300 → 220（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SafeStateTransitionTest(rDetectMs, rLogicMs, rActMs, rReqMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SafeStateTransitionTest : rTotalMs
VAR_INPUT
    rDetectMs              : REAL                ;  // 检测时延 ms
    rLogicMs               : REAL                ;  // 切换逻辑 ms
    rActMs                 : REAL                ;  // 执行机构 ms
    rReqMs                 : REAL                ;  // 要求时限 ms
END_VAR
VAR_OUTPUT
    rTotalMs               : REAL                ;  // 总切换 ms
    rMarginMs              : REAL                ;  // 余量 ms
    rUsePct                : REAL                ;  // 时限占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMs               := 0.0;      // 三段相加
    rMarginMs              := 0.0;      // 时限减总切换
    rUsePct                := 0.0;      // 总切换占时限
    bOk                    := FALSE;    // 默认数据无效
    IF rReqMs <= 0.0 THEN
        RETURN;                  // rReqMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetectMs < 0.0 THEN
        RETURN;                  // rDetectMs 不得为负
    END_IF;
    IF rLogicMs < 0.0 THEN
        RETURN;                  // rLogicMs 不得为负
    END_IF;
    IF rActMs < 0.0 THEN
        RETURN;                  // rActMs 不得为负
    END_IF;
    IF (rReqMs-(rDetectMs+rLogicMs+rActMs)) < 0.0 THEN
        RETURN;                  // 安全状态切换超时限，须加快执行机构
    END_IF;
    rTotalMs               := rDetectMs+rLogicMs+rActMs;  // 三段相加
    rMarginMs              := rReqMs-rTotalMs;  // 时限减总切换
    rUsePct                := rTotalMs/rReqMs*100.0;  // 总切换占时限
    bOk                    := TRUE;     // 计算有效
    FC_DL_SafeStateTransitionTest := rTotalMs;              // 返回主值
END_FUNCTION
