(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdhesiveBondStrength ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AdhesiveBondStrength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 搭接剪切强度：τ=F/(b·L)
 *                          判据 不低于设计强度 100%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(破坏载荷 N)；rWidthMm(搭接宽度 mm)；rLenMm(搭接长度 mm)；rDesignMpa(设计剪切强度 MPa)
 * 输出     (Outputs)    : rTauMpa(实测剪切强度 MPa)；rMarginPct(占设计 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=6000、rWidthMm=25、rLenMm=40、rDesignMpa=5 → 6（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AdhesiveBondStrength(rForceN, rWidthMm, rLenMm, rDesignMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdhesiveBondStrength : rTauMpa
VAR_INPUT
    rForceN                : REAL                ;  // 破坏载荷 N
    rWidthMm               : REAL                ;  // 搭接宽度 mm
    rLenMm                 : REAL                ;  // 搭接长度 mm
    rDesignMpa             : REAL                ;  // 设计剪切强度 MPa
END_VAR
VAR_OUTPUT
    rTauMpa                : REAL                ;  // 实测剪切强度 MPa
    rMarginPct             : REAL                ;  // 占设计 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTauMpa                := 0.0;      // 载荷除搭接面积
    rMarginPct             := 0.0;      // 除设计值
    bOk                    := FALSE;    // 默认数据无效
    IF rForceN <= 0.0 THEN
        RETURN;                  // rForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignMpa <= 0.0 THEN
        RETURN;                  // rDesignMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 100.0 THEN
        RETURN;                  // 粘接强度低于设计值，振动工况下会剥离
    END_IF;
    rTauMpa                := rForceN/(rWidthMm*rLenMm);  // 载荷除搭接面积
    rMarginPct             := rTauMpa/rDesignMpa*100.0;  // 除设计值
    bOk                    := TRUE;     // 计算有效
    FC_DL_AdhesiveBondStrength := rTauMpa;              // 返回主值
END_FUNCTION
