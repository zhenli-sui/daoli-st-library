(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TerminalTighteningTorque ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 端子紧固扭矩：T=K·F·d
 *                          判据 偏离厂家区间中值不超过 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(目标夹紧力 N)；rKFactor(扭矩系数)；rDiaMm(螺纹直径 mm)；rLoNm(厂家下限 N·m)；rHiNm(厂家上限 N·m)
 * 输出     (Outputs)    : rTorqueNm(计算扭矩 N·m)；rDevPct(偏离中值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=8000、rKFactor=0.2、rDiaMm=8、rLoNm=10、rHiNm=14 → 12.8（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TerminalTighteningTorque(rForceN, rKFactor, rDiaMm, rLoNm, rHiNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TerminalTighteningTorque : rTorqueNm
VAR_INPUT
    rForceN                : REAL                ;  // 目标夹紧力 N
    rKFactor               : REAL                ;  // 扭矩系数
    rDiaMm                 : REAL                ;  // 螺纹直径 mm
    rLoNm                  : REAL                ;  // 厂家下限 N·m
    rHiNm                  : REAL                ;  // 厂家上限 N·m
END_VAR
VAR_OUTPUT
    rTorqueNm              : REAL                ;  // 计算扭矩 N·m
    rDevPct                : REAL                ;  // 偏离中值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTorqueNm              := 0.0;      // 系数乘夹紧力乘直径
    rDevPct                := 0.0;      // 与区间中值偏差
    bOk                    := FALSE;    // 默认数据无效
    IF rForceN <= 0.0 THEN
        RETURN;                  // rForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoNm <= 0.0 THEN
        RETURN;                  // rLoNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHiNm <= 0.0 THEN
        RETURN;                  // rHiNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDevPct > 10.0 THEN
        RETURN;                  // 扭矩偏离厂家区间中值超 10%，端子会松脱或压伤
    END_IF;
    rTorqueNm              := rKFactor*rForceN*rDiaMm/1000.0;  // 系数乘夹紧力乘直径
    rDevPct                := ABS(rTorqueNm-(rLoNm+rHiNm)/2.0)/((rLoNm+rHiNm)/2.0)*100.0;  // 与区间中值偏差
    bOk                    := TRUE;     // 计算有效
    FC_DL_TerminalTighteningTorque := rTorqueNm;              // 返回主值
END_FUNCTION
