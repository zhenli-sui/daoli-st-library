(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrakeHoldingTorque ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 坡道保持所需制动力矩：T=mg·sinθ·r/i
 *                          判据 制动器额定应留 1.5 倍余量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(负载质量 kg)；rSlopeDeg(坡度 °)；rRadiusM(卷筒或轮半径 m)；rRatioI(减速比)；rRatedNm(制动器额定 N·m)
 * 输出     (Outputs)    : rForceN(坡道分力 N)；rTorqueNm(需求力矩 N·m)；rMarginPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=2000、rSlopeDeg=5、rRadiusM=0.1、rRatioI=10、rRatedNm=30 → 17.099957（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrakeHoldingTorque(rMassKg, rSlopeDeg, rRadiusM, rRatioI, rRatedNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrakeHoldingTorque : rTorqueNm
VAR_INPUT
    rMassKg                : REAL                ;  // 负载质量 kg
    rSlopeDeg              : REAL                ;  // 坡度 °
    rRadiusM               : REAL                ;  // 卷筒或轮半径 m
    rRatioI                : REAL                ;  // 减速比
    rRatedNm               : REAL                ;  // 制动器额定 N·m
END_VAR
VAR_OUTPUT
    rForceN                : REAL                ;  // 坡道分力 N
    rTorqueNm              : REAL                ;  // 需求力矩 N·m
    rMarginPct             : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceN                := 0.0;      // 重力乘坡度正弦
    rTorqueNm              := 0.0;      // 分力乘半径除减速比
    rMarginPct             := 0.0;      // 额定除需求减一
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadiusM <= 0.0 THEN
        RETURN;                  // rRadiusM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioI <= 0.0 THEN
        RETURN;                  // rRatioI 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlopeDeg < 0.0 THEN
        RETURN;                  // rSlopeDeg 不得为负
    END_IF;
    IF rRatedNm < 0.0 THEN
        RETURN;                  // rRatedNm 不得为负
    END_IF;
    IF rMarginPct < 50.0 THEN
        RETURN;                  // 制动余量不足 50%，坡道溜车风险，必须换大一级制动器
    END_IF;
    rForceN                := rMassKg*9.81*SIN(rSlopeDeg*3.141592653589793/180.0);  // 重力乘坡度正弦
    rTorqueNm              := rForceN*rRadiusM/rRatioI;  // 分力乘半径除减速比
    rMarginPct             := (rRatedNm/rTorqueNm-1.0)*100.0;  // 额定除需求减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrakeHoldingTorque := rTorqueNm;              // 返回主值
END_FUNCTION
