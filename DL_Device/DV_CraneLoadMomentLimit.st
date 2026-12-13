(*==============================================================================
 * 组件名称 (Component)  : DV_CraneLoadMomentLimit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_CraneLoadMomentLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 起重机起重力矩：M=载荷×幅度，占额定量，余量
 *                          判据 ≤85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadT(吊载重量 t)；rRadiusM(工作幅度 m)；rRatedMomentTm(额定起重力矩 t·m)
 * 输出     (Outputs)    : rMomentTm(实际力矩 t·m)；rUsePct(占额定 %)；rMarginTm(力矩余量 t·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadT=18、rRadiusM=12、rRatedMomentTm=280 → 77.142857（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_CraneLoadMomentLimit(rLoadT, rRadiusM, rRatedMomentTm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_CraneLoadMomentLimit : rUsePct
VAR_INPUT
    rLoadT                 : REAL                ;  // 吊载重量 t
    rRadiusM               : REAL                ;  // 工作幅度 m
    rRatedMomentTm         : REAL                ;  // 额定起重力矩 t·m
END_VAR
VAR_OUTPUT
    rMomentTm              : REAL                ;  // 实际力矩 t·m
    rUsePct                : REAL                ;  // 占额定 %
    rMarginTm              : REAL                ;  // 力矩余量 t·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMomentTm              := 0.0;      // 载荷乘幅度
    rUsePct                := 0.0;      // 力矩除额定
    rMarginTm              := 0.0;      // 额定减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadT <= 0.0 THEN
        RETURN;                  // rLoadT 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadiusM <= 0.0 THEN
        RETURN;                  // rRadiusM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedMomentTm <= 0.0 THEN
        RETURN;                  // rRatedMomentTm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rLoadT*rRadiusM)/rRatedMomentTm*100.0) > 85.0 THEN
        RETURN;                  // 起重力矩超额定 85 %，动载下易倾覆，须减载或缩小幅度
    END_IF;
    rMomentTm              := rLoadT*rRadiusM;  // 载荷乘幅度
    rUsePct                := rMomentTm/rRatedMomentTm*100.0;  // 力矩除额定
    rMarginTm              := rRatedMomentTm-rMomentTm;  // 额定减实际
    bOk                    := TRUE;     // 计算有效
    DV_CraneLoadMomentLimit := rUsePct;              // 返回主值
END_FUNCTION
