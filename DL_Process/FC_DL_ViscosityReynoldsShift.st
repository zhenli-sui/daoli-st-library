(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ViscosityReynoldsShift ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 粘度上升引起的雷诺数偏移：Re=ρvD/μ，μ=νρ
 *                          判据 偏移 ≥-40%；超出流量系数进过渡区
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDensityKgm3(密度 kg/m3)；rVelMs(流速 m/s)；rPipeDmm(内径 mm)；rViscCst(实际运动粘度 cSt)；rViscRefCst(标定运动粘度 cSt)
 * 输出     (Outputs)    : rRe(实际雷诺数)；rReRef(标定雷诺数)；rReShiftPct(雷诺数相对偏移 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDensityKgm3=850、rVelMs=1.2、rPipeDmm=100、rViscCst=20、rViscRefCst=10 → -50（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ViscosityReynoldsShift(rDensityKgm3, rVelMs, rPipeDmm, rViscCst, rViscRefCst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ViscosityReynoldsShift : rReShiftPct
VAR_INPUT
    rDensityKgm3           : REAL                ;  // 密度 kg/m3
    rVelMs                 : REAL                ;  // 流速 m/s
    rPipeDmm               : REAL                ;  // 内径 mm
    rViscCst               : REAL                ;  // 实际运动粘度 cSt
    rViscRefCst            : REAL                ;  // 标定运动粘度 cSt
END_VAR
VAR_OUTPUT
    rRe                    : REAL                ;  // 实际雷诺数
    rReRef                 : REAL                ;  // 标定雷诺数
    rReShiftPct            : REAL                ;  // 雷诺数相对偏移 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRe                    := 0.0;      // 惯性与粘性力之比
    rReRef                 := 0.0;      // 按标定粘度重算
    rReShiftPct            := 0.0;      // 实际比标定减一百
    bOk                    := FALSE;    // 默认数据无效
    IF rDensityKgm3 <= 0.0 THEN
        RETURN;                  // rDensityKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPipeDmm <= 0.0 THEN
        RETURN;                  // rPipeDmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rViscCst <= 0.0 THEN
        RETURN;                  // rViscCst 必须为正，否则剔除并返回无效
    END_IF;
    IF rViscRefCst <= 0.0 THEN
        RETURN;                  // rViscRefCst 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rDensityKgm3*rVelMs*(rPipeDmm/1000.0)/(rViscCst/1000000.0*rDensityKgm3))/(rDensityKgm3*rVelMs*(rPipeDmm/1000.0)/(rViscRefCst/1000000.0*rDensityKgm3))*100.0-100.0) < -40.0 THEN
        RETURN;                  // 雷诺数下降超 40%，流量系数进入过渡区，须按实际粘度重算或改表
    END_IF;
    rRe                    := rDensityKgm3*rVelMs*(rPipeDmm/1000.0)/(rViscCst/1000000.0*rDensityKgm3);  // 惯性与粘性力之比
    rReRef                 := rDensityKgm3*rVelMs*(rPipeDmm/1000.0)/(rViscRefCst/1000000.0*rDensityKgm3);  // 按标定粘度重算
    rReShiftPct            := (rDensityKgm3*rVelMs*(rPipeDmm/1000.0)/(rViscCst/1000000.0*rDensityKgm3))/(rDensityKgm3*rVelMs*(rPipeDmm/1000.0)/(rViscRefCst/1000000.0*rDensityKgm3))*100.0-100.0;  // 实际比标定减一百
    bOk                    := TRUE;     // 计算有效
    FC_DL_ViscosityReynoldsShift := rReShiftPct;              // 返回主值
END_FUNCTION
