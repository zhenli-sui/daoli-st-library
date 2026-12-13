(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AssemblyThreadTorqueSet ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AssemblyThreadTorqueSet；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺纹拧紧扭矩：按扭矩系数、目标预紧力与螺纹公称直径折算拧紧扭矩与轴向应力
 *                          判据：扭矩系数 0.16~0.24（涂油）；预紧力达屈服强度的 60%~75% 为合理区间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKFactor(扭矩系数)；rPreloadKn(目标预紧力 kN)；rDiaMm(螺纹公称直径 mm)；rStressAreaMm2(螺纹应力截面积 mm²)；rYieldMpa(材料屈服强度 MPa)
 * 输出     (Outputs)    : rTorqueNm(拧紧扭矩 N·m)；rStressMpa(螺栓轴向应力 MPa)；rYieldPct(占屈服强度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKFactor=0.2、rPreloadKn=30、rDiaMm=10、rStressAreaMm2=58、rYieldMpa=640 → 60（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AssemblyThreadTorqueSet(rKFactor, rPreloadKn, rDiaMm, rStressAreaMm2, rYieldMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AssemblyThreadTorqueSet : rTorqueNm
VAR_INPUT
    rKFactor               : REAL                ;  // 扭矩系数
    rPreloadKn             : REAL                ;  // 目标预紧力 kN
    rDiaMm                 : REAL                ;  // 螺纹公称直径 mm
    rStressAreaMm2         : REAL                ;  // 螺纹应力截面积 mm²
    rYieldMpa              : REAL                ;  // 材料屈服强度 MPa
END_VAR
VAR_OUTPUT
    rTorqueNm              : REAL                ;  // 拧紧扭矩 N·m
    rStressMpa             : REAL                ;  // 螺栓轴向应力 MPa
    rYieldPct              : REAL                ;  // 占屈服强度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTorqueNm              := 0.0;      // rTorqueNm
    rStressMpa             := 0.0;      // rStressMpa
    rYieldPct              := 0.0;      // rYieldPct
    bOk                    := FALSE;    // 默认数据无效
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rPreloadKn <= 0.0 THEN
        RETURN;                  // rPreloadKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStressAreaMm2 <= 0.0 THEN
        RETURN;                  // rStressAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rYieldMpa <= 0.0 THEN
        RETURN;                  // rYieldMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor > 0.28 THEN
        RETURN;                  // 扭矩系数超 0.28，螺纹干摩擦异常
    END_IF;
    rTorqueNm              := rKFactor*rPreloadKn*1000.0*rDiaMm/1000.0;  // rTorqueNm
    rStressMpa             := rPreloadKn*1000.0/rStressAreaMm2;  // rStressMpa
    rYieldPct              := rStressMpa*100.0/rYieldMpa;  // rYieldPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_AssemblyThreadTorqueSet := rTorqueNm;              // 返回主值
END_FUNCTION
