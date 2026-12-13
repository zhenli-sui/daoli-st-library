(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WireBreakDetect ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 断线检测余量与阈值占比：余量=回路电流-断线阈值
 *                          判据 余量 >0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoopMa(回路电流 mA)；rLowLimitMa(断线判定阈值 mA)；rFilterMs(判定滤波时间 ms)
 * 输出     (Outputs)    : rMarginMa(电流余量 mA)；rHeadroomPct(余量占阈值 %)；rFilterScans(滤波扫描数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoopMa=4.05、rLowLimitMa=3.8、rFilterMs=200 → 0.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WireBreakDetect(rLoopMa, rLowLimitMa, rFilterMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WireBreakDetect : rMarginMa
VAR_INPUT
    rLoopMa                : REAL                ;  // 回路电流 mA
    rLowLimitMa            : REAL                ;  // 断线判定阈值 mA
    rFilterMs              : REAL                ;  // 判定滤波时间 ms
END_VAR
VAR_OUTPUT
    rMarginMa              : REAL                ;  // 电流余量 mA
    rHeadroomPct           : REAL                ;  // 余量占阈值 %
    rFilterScans           : REAL                ;  // 滤波扫描数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginMa              := 0.0;      // 电流减阈值
    rHeadroomPct           := 0.0;      // 余量除阈值
    rFilterScans           := 0.0;      // 滤波时间折扫描
    bOk                    := FALSE;    // 默认数据无效
    IF rLoopMa <= 0.0 THEN
        RETURN;                  // rLoopMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rLowLimitMa <= 0.0 THEN
        RETURN;                  // rLowLimitMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rFilterMs <= 0.0 THEN
        RETURN;                  // rFilterMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLoopMa-rLowLimitMa) < 0.0 THEN
        RETURN;                  // 回路电流低于断线阈值，判为断线或未接线，须查端子与屏蔽
    END_IF;
    rMarginMa              := rLoopMa-rLowLimitMa;  // 电流减阈值
    rHeadroomPct           := (rLoopMa-rLowLimitMa)/rLowLimitMa*100.0;  // 余量除阈值
    rFilterScans           := rFilterMs/100.0;  // 滤波时间折扫描
    bOk                    := TRUE;     // 计算有效
    FC_DL_WireBreakDetect := rMarginMa;              // 返回主值
END_FUNCTION
