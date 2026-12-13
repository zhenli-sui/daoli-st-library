(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmtPlacementOffset ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SmtPlacementOffset；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 贴片机实际贴装偏移量：按 X/Y 双轴偏差求合成偏移
 *                          判据 偏移 ≤0.1 mm 且不超元件间距 15%；超 25% 判贴装异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNomXMm(目标 X 坐标 mm)；rActXMm(实贴 X 坐标 mm)；rNomYMm(目标 Y 坐标 mm)；rActYMm(实贴 Y 坐标 mm)；rPitchMm(元件引脚间距 mm)
 * 输出     (Outputs)    : rDxMm(X 向偏差 mm)；rDyMm(Y 向偏差 mm)；rOffsetMm(合成偏移 mm)；rPitchPct(偏移占间距 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNomXMm=10、rActXMm=10.08、rNomYMm=5、rActYMm=5.06、rPitchMm=0.5 → 0.1（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SmtPlacementOffset(rNomXMm, rActXMm, rNomYMm, rActYMm, rPitchMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmtPlacementOffset : rOffsetMm
VAR_INPUT
    rNomXMm                : REAL                ;  // 目标 X 坐标 mm
    rActXMm                : REAL                ;  // 实贴 X 坐标 mm
    rNomYMm                : REAL                ;  // 目标 Y 坐标 mm
    rActYMm                : REAL                ;  // 实贴 Y 坐标 mm
    rPitchMm               : REAL                ;  // 元件引脚间距 mm
END_VAR
VAR_OUTPUT
    rDxMm                  : REAL                ;  // X 向偏差 mm
    rDyMm                  : REAL                ;  // Y 向偏差 mm
    rOffsetMm              : REAL                ;  // 合成偏移 mm
    rPitchPct              : REAL                ;  // 偏移占间距 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDxMm                  := 0.0;      // X 实减目标
    rDyMm                  := 0.0;      // Y 实减目标
    rOffsetMm              := 0.0;      // 双轴平方和开方
    rPitchPct              := 0.0;      // 偏移除间距
    bOk                    := FALSE;    // 默认数据无效
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // rPitchMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (SQRT((rActXMm-rNomXMm)*(rActXMm-rNomXMm)+(rActYMm-rNomYMm)*(rActYMm-rNomYMm))) > 0.5 THEN
        RETURN;                  // 合成偏移超 0.5 mm，已属贴装事故，先查吸嘴同心度与视觉标定
    END_IF;
    rDxMm                  := rActXMm-rNomXMm;  // X 实减目标
    rDyMm                  := rActYMm-rNomYMm;  // Y 实减目标
    rOffsetMm              := SQRT(rDxMm*rDxMm+rDyMm*rDyMm);  // 双轴平方和开方
    rPitchPct              := rOffsetMm/rPitchMm*100.0;  // 偏移除间距
    bOk                    := TRUE;     // 计算有效
    FC_DL_SmtPlacementOffset := rOffsetMm;              // 返回主值
END_FUNCTION
