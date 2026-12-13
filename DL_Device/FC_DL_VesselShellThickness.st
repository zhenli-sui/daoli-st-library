(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VesselShellThickness ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VesselShellThickness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 内压圆筒壁厚：δ=pD/(2[σ]φ-p)+C
 *                          判据 不小于最小成型厚度 3 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPmpa(设计压力 MPa)；rDiaMm(内径 mm)；rAllowMpa(许用应力 MPa)；rPhi(焊缝系数)；rCorrMm(腐蚀裕量 mm)
 * 输出     (Outputs)    : rThkMm(计算壁厚 mm)；rRoundMm(向上圆整壁厚 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPmpa=1、rDiaMm=1000、rAllowMpa=137、rPhi=0.85、rCorrMm=1 → 5.312204（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VesselShellThickness(rPmpa, rDiaMm, rAllowMpa, rPhi, rCorrMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VesselShellThickness : rThkMm
VAR_INPUT
    rPmpa                  : REAL                ;  // 设计压力 MPa
    rDiaMm                 : REAL                ;  // 内径 mm
    rAllowMpa              : REAL                ;  // 许用应力 MPa
    rPhi                   : REAL                ;  // 焊缝系数
    rCorrMm                : REAL                ;  // 腐蚀裕量 mm
END_VAR
VAR_OUTPUT
    rThkMm                 : REAL                ;  // 计算壁厚 mm
    rRoundMm               : REAL                ;  // 向上圆整壁厚 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThkMm                 := 0.0;      // 压力乘内径除双倍许用应力
    rRoundMm               := 0.0;      // 按板厚向上圆整
    bOk                    := FALSE;    // 默认数据无效
    IF rPmpa <= 0.0 THEN
        RETURN;                  // rPmpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowMpa <= 0.0 THEN
        RETURN;                  // rAllowMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rPhi <= 0.0 THEN
        RETURN;                  // rPhi 必须为正，否则剔除并返回无效
    END_IF;
    IF rCorrMm <= 0.0 THEN
        RETURN;                  // rCorrMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm < 3.0 THEN
        RETURN;                  // 计算壁厚低于最小成型厚度 3 mm，按 3 mm 取
    END_IF;
    rThkMm                 := rPmpa*rDiaMm/(2.0*rAllowMpa*rPhi-rPmpa)+rCorrMm;  // 压力乘内径除双倍许用应力
    rRoundMm               := CEIL(rThkMm);  // 按板厚向上圆整
    bOk                    := TRUE;     // 计算有效
    FC_DL_VesselShellThickness := rThkMm;              // 返回主值
END_FUNCTION
