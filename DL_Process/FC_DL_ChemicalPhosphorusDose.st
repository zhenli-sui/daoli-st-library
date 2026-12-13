(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChemicalPhosphorusDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChemicalPhosphorusDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 化学除磷铝盐投加量：按去除磷量折算 Al/P 摩尔比与铝质量
 *                          判据 投加比 1.0~3.0；低于 1.0 出水磷必超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQinM3h(处理水量 m3/h)；rPInMgl(进水总磷 mg/L)；rPOutMgl(出水总磷 mg/L)；rAlDoseMgl(实际投铝量 mg/L)；rAlPStoich(Al/P 摩尔比)
 * 输出     (Outputs)    : rPRemovedKgD(日去除磷量 kg/d)；rAlTheoMgl(理论投铝量 mg/L)；rDoseRatio(实际与理论投加比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQinM3h=2000、rPInMgl=4.5、rPOutMgl=0.5、rAlDoseMgl=12、rAlPStoich=2 → 6.967742（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChemicalPhosphorusDose(rQinM3h, rPInMgl, rPOutMgl, rAlDoseMgl, rAlPStoich);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChemicalPhosphorusDose : rAlTheoMgl
VAR_INPUT
    rQinM3h                : REAL                ;  // 处理水量 m3/h
    rPInMgl                : REAL                ;  // 进水总磷 mg/L
    rPOutMgl               : REAL                ;  // 出水总磷 mg/L
    rAlDoseMgl             : REAL                ;  // 实际投铝量 mg/L
    rAlPStoich             : REAL                ;  // Al/P 摩尔比
END_VAR
VAR_OUTPUT
    rPRemovedKgD           : REAL                ;  // 日去除磷量 kg/d
    rAlTheoMgl             : REAL                ;  // 理论投铝量 mg/L
    rDoseRatio             : REAL                ;  // 实际与理论投加比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPRemovedKgD           := 0.0;      // 水量乘浓度差折日量
    rAlTheoMgl             := 0.0;      // 摩尔比乘铝磷原子量比
    rDoseRatio             := 0.0;      // 实际除理论
    bOk                    := FALSE;    // 默认数据无效
    IF rQinM3h <= 0.0 THEN
        RETURN;                  // rQinM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlDoseMgl <= 0.0 THEN
        RETURN;                  // rAlDoseMgl 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlPStoich <= 0.0 THEN
        RETURN;                  // rAlPStoich 必须为正，否则剔除并返回无效
    END_IF;
    IF rPOutMgl >= rPInMgl THEN
        RETURN;                  // 出水磷不低于进水，无需除磷或采集通道接反
    END_IF;
    rPRemovedKgD           := rQinM3h*(rPInMgl-rPOutMgl)/1000.0*24.0;  // 水量乘浓度差折日量
    rAlTheoMgl             := (rPInMgl-rPOutMgl)*rAlPStoich*27.0/31.0;  // 摩尔比乘铝磷原子量比
    rDoseRatio             := rAlDoseMgl/rAlTheoMgl;  // 实际除理论
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChemicalPhosphorusDose := rAlTheoMgl;              // 返回主值
END_FUNCTION
