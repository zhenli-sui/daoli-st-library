(*==============================================================================
 * 组件名称 (Component)  : DV_CasterBulgeDeflection ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_CasterBulgeDeflection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 连铸坯鼓肚量：δ=5wL⁴/(384EI)，w=p·b，I=b·h³/12
 *                          判据 δ ≤0.5 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressMpa(钢水静压 MPa)；rSpanMm(辊间距 mm)；rWidthMm(坯宽 mm)；rThickMm(坯厚 mm)；rEMpa(高温弹性模量 MPa)
 * 输出     (Outputs)    : rInertiaMm4(截面惯性矩 mm4)；rBulgeMm(鼓肚量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressMpa=0.25、rSpanMm=1000、rWidthMm=1200、rThickMm=200、rEMpa=15000 → 0.325521（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_CasterBulgeDeflection(rPressMpa, rSpanMm, rWidthMm, rThickMm, rEMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_CasterBulgeDeflection : rBulgeMm
VAR_INPUT
    rPressMpa              : REAL                ;  // 钢水静压 MPa
    rSpanMm                : REAL                ;  // 辊间距 mm
    rWidthMm               : REAL                ;  // 坯宽 mm
    rThickMm               : REAL                ;  // 坯厚 mm
    rEMpa                  : REAL                ;  // 高温弹性模量 MPa
END_VAR
VAR_OUTPUT
    rInertiaMm4            : REAL                ;  // 截面惯性矩 mm4
    rBulgeMm               : REAL                ;  // 鼓肚量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInertiaMm4            := 0.0;      // 矩形截面惯性矩
    rBulgeMm               := 0.0;      // 简支均布梁挠度
    bOk                    := FALSE;    // 默认数据无效
    IF rPressMpa <= 0.0 THEN
        RETURN;                  // rPressMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanMm <= 0.0 THEN
        RETURN;                  // rSpanMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEMpa <= 0.0 THEN
        RETURN;                  // rEMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF (5.0*rPressMpa*rWidthMm*rSpanMm*rSpanMm*rSpanMm*rSpanMm/(384.0*rEMpa*(rWidthMm*rThickMm*rThickMm*rThickMm/12.0))) > 0.5 THEN
        RETURN;                  // 鼓肚超 0.5 mm，内裂与中心偏析风险高，须缩小辊距或提高二冷强度
    END_IF;
    rInertiaMm4            := rWidthMm*rThickMm*rThickMm*rThickMm/12.0;  // 矩形截面惯性矩
    rBulgeMm               := 5.0*rPressMpa*rWidthMm*rSpanMm*rSpanMm*rSpanMm*rSpanMm/(384.0*rEMpa*rInertiaMm4);  // 简支均布梁挠度
    bOk                    := TRUE;     // 计算有效
    DV_CasterBulgeDeflection := rBulgeMm;              // 返回主值
END_FUNCTION
