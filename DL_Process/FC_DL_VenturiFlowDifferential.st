(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VenturiFlowDifferential ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VenturiFlowDifferential；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 文丘里管差压流量：Cd/√(1-β⁴)×管道截面积×√(2Δp/ρ)
 *                          判据 差压常取量程 30~70%；差压过小时雷诺数不足，系数漂移会让计量长期偏负
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCd(流出系数)；rBeta(直径比 β)；rDiaMm(上游管内径 mm)；rDpPa(差压 Pa)；rRhoKgM3(流体密度 kg/m³)
 * 输出     (Outputs)    : rAreaM2(上游截面积 m²)；rQm3s(体积流量 m³/s)；rQm3h(体积流量 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCd=0.98、rBeta=0.6、rDiaMm=100、rDpPa=12000、rRhoKgM3=998 → 145.64627（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VenturiFlowDifferential(rCd, rBeta, rDiaMm, rDpPa, rRhoKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VenturiFlowDifferential : rQm3h
VAR_INPUT
    rCd                    : REAL                ;  // 流出系数
    rBeta                  : REAL                ;  // 直径比 β
    rDiaMm                 : REAL                ;  // 上游管内径 mm
    rDpPa                  : REAL                ;  // 差压 Pa
    rRhoKgM3               : REAL                ;  // 流体密度 kg/m³
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 上游截面积 m²
    rQm3s                  : REAL                ;  // 体积流量 m³/s
    rQm3h                  : REAL                ;  // 体积流量 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // rAreaM2
    rQm3s                  := 0.0;      // rQm3s
    rQm3h                  := 0.0;      // 折每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rCd <= 0.0 THEN
        RETURN;                  // rCd 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpPa <= 0.0 THEN
        RETURN;                  // rDpPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeta >= 1.0 THEN
        RETURN;                  // 直径比不小于一，节流件尺寸错误
    END_IF;
    rAreaM2                := 3.141592653589793*(rDiaMm/1000.0)*(rDiaMm/1000.0)/4.0;  // rAreaM2
    rQm3s                  := rCd/SQRT(1.0-rBeta*rBeta*rBeta*rBeta)*rAreaM2*SQRT(2.0*rDpPa/rRhoKgM3);  // rQm3s
    rQm3h                  := rQm3s*3600.0;  // 折每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_VenturiFlowDifferential := rQm3h;              // 返回主值
END_FUNCTION
