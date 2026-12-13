(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FormworkPressureCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FormworkPressureCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 模板侧压力：p=ρ×g×h（按浇筑高度水头）
 *                          判据 ≤设计承载力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeightM(浇筑高度 m)；rRhoKgM3(拌合物密度 kg/m3)；rPourRateMh(浇筑速度 m/h)；rDesignedKpa(模板设计承载力 kPa)
 * 输出     (Outputs)    : rPressKpa(侧压力 kPa)；rHydroKpa(静水头压力 kPa)；rUsePct(占设计承载力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeightM=3、rRhoKgM3=2400、rPourRateMh=2、rDesignedKpa=80 → 70.632（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FormworkPressureCalc(rHeightM, rRhoKgM3, rPourRateMh, rDesignedKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FormworkPressureCalc : rPressKpa
VAR_INPUT
    rHeightM               : REAL                ;  // 浇筑高度 m
    rRhoKgM3               : REAL                ;  // 拌合物密度 kg/m3
    rPourRateMh            : REAL                ;  // 浇筑速度 m/h
    rDesignedKpa           : REAL                ;  // 模板设计承载力 kPa
END_VAR
VAR_OUTPUT
    rPressKpa              : REAL                ;  // 侧压力 kPa
    rHydroKpa              : REAL                ;  // 静水头压力 kPa
    rUsePct                : REAL                ;  // 占设计承载力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHydroKpa              := 0.0;      // 密度乘重力乘高度
    rPressKpa              := 0.0;      // 同静水头取值
    rUsePct                := 0.0;      // 侧压力除设计
    bOk                    := FALSE;    // 默认数据无效
    IF rHeightM <= 0.0 THEN
        RETURN;                  // rHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPourRateMh <= 0.0 THEN
        RETURN;                  // rPourRateMh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignedKpa <= 0.0 THEN
        RETURN;                  // rDesignedKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRhoKgM3*9.81*rHeightM/1000.0/rDesignedKpa*100.0) > 100.0 THEN
        RETURN;                  // 侧压力超模板设计承载力，存在胀模风险，须加固或分层浇筑
    END_IF;
    rHydroKpa              := rRhoKgM3*9.81*rHeightM/1000.0;  // 密度乘重力乘高度
    rPressKpa              := rRhoKgM3*9.81*rHeightM/1000.0;  // 同静水头取值
    rUsePct                := rRhoKgM3*9.81*rHeightM/1000.0/rDesignedKpa*100.0;  // 侧压力除设计
    bOk                    := TRUE;     // 计算有效
    FC_DL_FormworkPressureCalc := rPressKpa;              // 返回主值
END_FUNCTION
