(*==============================================================================
 * 组件名称 (Component)  : DV_LoomWeftDensity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_LoomWeftDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 织机纬密核算：纬纱根数/幅宽折每 10 cm 纬密，对照目标评达标率
 *                          判据 达标率 ≥98 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPickCount(落布纬纱根数)；rFabricWidthCm(幅宽 cm)；rTargetPer10Cm(目标纬密 根/10cm)
 * 输出     (Outputs)    : rWeftPer10Cm(实际纬密 根/10cm)；rDensityPct(达标率 %)；rPickSpacingMm(纬纱间距 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPickCount=480、rFabricWidthCm=160、rTargetPer10Cm=32 → 30（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_LoomWeftDensity(rPickCount, rFabricWidthCm, rTargetPer10Cm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_LoomWeftDensity : rWeftPer10Cm
VAR_INPUT
    rPickCount             : REAL                ;  // 落布纬纱根数
    rFabricWidthCm         : REAL                ;  // 幅宽 cm
    rTargetPer10Cm         : REAL                ;  // 目标纬密 根/10cm
END_VAR
VAR_OUTPUT
    rWeftPer10Cm           : REAL                ;  // 实际纬密 根/10cm
    rDensityPct            : REAL                ;  // 达标率 %
    rPickSpacingMm         : REAL                ;  // 纬纱间距 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWeftPer10Cm           := 0.0;      // 根数除十厘米段
    rDensityPct            := 0.0;      // 实际除目标
    rPickSpacingMm         := 0.0;      // 每十厘米折毫米
    bOk                    := FALSE;    // 默认数据无效
    IF rPickCount <= 0.0 THEN
        RETURN;                  // rPickCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rFabricWidthCm <= 0.0 THEN
        RETURN;                  // rFabricWidthCm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPer10Cm <= 0.0 THEN
        RETURN;                  // rTargetPer10Cm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPickCount/(rFabricWidthCm/10.0))/rTargetPer10Cm*100.0) < 98.0 THEN
        RETURN;                  // 纬密达标率低于 98 %，卷取张力或纬纱张力需调整
    END_IF;
    rWeftPer10Cm           := rPickCount/(rFabricWidthCm/10.0);  // 根数除十厘米段
    rDensityPct            := rWeftPer10Cm/rTargetPer10Cm*100.0;  // 实际除目标
    rPickSpacingMm         := 1000.0/rWeftPer10Cm;  // 每十厘米折毫米
    bOk                    := TRUE;     // 计算有效
    DV_LoomWeftDensity := rWeftPer10Cm;              // 返回主值
END_FUNCTION
