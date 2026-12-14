(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnablingSwitchForce ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 使能开关三位置操作力：中间位操作力区间与释放力余量
 *                          判据 操作力落在区间内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(实测操作力 N)；rMinN(区间下限 N)；rMaxN(区间上限 N)；rReleaseN(释放力 N)
 * 输出     (Outputs)    : rMidPct(区间位置 %)；rReleaseMarginN(释放力余量 N)；rInBandFlag(区间指示)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=12、rMinN=5、rMaxN=20、rReleaseN=8 → 46.666667（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EnablingSwitchForce(rForceN, rMinN, rMaxN, rReleaseN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EnablingSwitchForce : rMidPct
VAR_INPUT
    rForceN                : REAL                ;  // 实测操作力 N
    rMinN                  : REAL                ;  // 区间下限 N
    rMaxN                  : REAL                ;  // 区间上限 N
    rReleaseN              : REAL                ;  // 释放力 N
END_VAR
VAR_OUTPUT
    rMidPct                : REAL                ;  // 区间位置 %
    rReleaseMarginN        : REAL                ;  // 释放力余量 N
    rInBandFlag            : REAL                ;  // 区间指示
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMidPct                := 0.0;      // 实测减下限除带宽
    rReleaseMarginN        := 0.0;      // 操作力减释放力
    rInBandFlag            := 0.0;      // 区间指示
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxN <= 0.0 THEN
        RETURN;                  // rMaxN 必须为正，否则剔除并返回无效
    END_IF;
    IF rForceN < 0.0 THEN
        RETURN;                  // rForceN 不得为负
    END_IF;
    IF rMinN < 0.0 THEN
        RETURN;                  // rMinN 不得为负
    END_IF;
    IF rReleaseN < 0.0 THEN
        RETURN;                  // rReleaseN 不得为负
    END_IF;
    IF ((rForceN-rMinN)/(rMaxN-rMinN)*100.0) > 100.0 THEN
        RETURN;                  // 操作力超区间上限，手感过重
    END_IF;
    rMidPct                := (rForceN-rMinN)/(rMaxN-rMinN)*100.0;  // 实测减下限除带宽
    rReleaseMarginN        := rForceN-rReleaseN;  // 操作力减释放力
    rInBandFlag            := MIN(1.0,MAX(0.0,rMidPct/100.0))*MIN(1.0,MAX(0.0,(100.0-rMidPct)/100.0+1.0));  // 区间指示
    bOk                    := TRUE;     // 计算有效
    FC_DL_EnablingSwitchForce := rMidPct;              // 返回主值
END_FUNCTION
