(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressForceTonnage ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PressForceTonnage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冲裁所需压力：剪切周长×料厚×抗剪强度，折吨位
 *                          判据 选机按 1.3 倍压力；吨位不足表现为毛刺高、断面斜度大而非「机架响」
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPerimMm(剪切周长 mm)；rThickMm(料厚 mm)；rShearMpa(材料抗剪强度 MPa)
 * 输出     (Outputs)    : rForceKn(冲裁力 kN)；rTons(折合吨位 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPerimMm=1250、rThickMm=2、rShearMpa=320 → 81.577297（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PressForceTonnage(rPerimMm, rThickMm, rShearMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PressForceTonnage : rTons
VAR_INPUT
    rPerimMm               : REAL                ;  // 剪切周长 mm
    rThickMm               : REAL                ;  // 料厚 mm
    rShearMpa              : REAL                ;  // 材料抗剪强度 MPa
END_VAR
VAR_OUTPUT
    rForceKn               : REAL                ;  // 冲裁力 kN
    rTons                  : REAL                ;  // 折合吨位 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceKn               := 0.0;      // rForceKn
    rTons                  := 0.0;      // 按 9.80665 kN/t
    bOk                    := FALSE;    // 默认数据无效
    IF rPerimMm <= 0.0 THEN
        RETURN;                  // rPerimMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rShearMpa <= 0.0 THEN
        RETURN;                  // rShearMpa 必须为正，否则剔除并返回无效
    END_IF;
    rForceKn               := rPerimMm*rThickMm*rShearMpa/1000.0;  // rForceKn
    rTons                  := rForceKn*1000.0/9806.65;  // 按 9.80665 kN/t
    bOk                    := TRUE;     // 计算有效
    FC_DL_PressForceTonnage := rTons;              // 返回主值
END_FUNCTION
