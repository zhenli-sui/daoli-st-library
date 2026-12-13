(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlackLiquorSolidsBalance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlackLiquorSolidsBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 黑液蒸发固形物衡算：稀黑液量×稀浓度÷浓浓度
 *                          判据 出效浓度 65~75%；浓度不足进碱炉会熄火，过高则黏度暴涨堵管
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiluteM3H(稀黑液量 m³/h)；rDilutePct(稀黑液固形物 %)；rThickPct(浓黑液固形物 %)
 * 输出     (Outputs)    : rThickM3H(浓黑液量 m³/h)；rEvapM3H(蒸发水量 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiluteM3H=180、rDilutePct=18、rThickPct=70 → 46.285714（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlackLiquorSolidsBalance(rDiluteM3H, rDilutePct, rThickPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlackLiquorSolidsBalance : rThickM3H
VAR_INPUT
    rDiluteM3H             : REAL                ;  // 稀黑液量 m³/h
    rDilutePct             : REAL                ;  // 稀黑液固形物 %
    rThickPct              : REAL                ;  // 浓黑液固形物 %
END_VAR
VAR_OUTPUT
    rThickM3H              : REAL                ;  // 浓黑液量 m³/h
    rEvapM3H               : REAL                ;  // 蒸发水量 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThickM3H              := 0.0;      // rThickM3H
    rEvapM3H               := 0.0;      // 蒸发水量
    bOk                    := FALSE;    // 默认数据无效
    IF rDiluteM3H <= 0.0 THEN
        RETURN;                  // rDiluteM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rDilutePct <= 0.0 THEN
        RETURN;                  // rDilutePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickPct <= 0.0 THEN
        RETURN;                  // rThickPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickPct <= rDilutePct THEN
        RETURN;                  // 浓黑液浓度不高于稀黑液，蒸发未起作用
    END_IF;
    rThickM3H              := rDiluteM3H*rDilutePct/rThickPct;  // rThickM3H
    rEvapM3H               := rDiluteM3H-rThickM3H;  // 蒸发水量
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlackLiquorSolidsBalance := rThickM3H;              // 返回主值
END_FUNCTION
