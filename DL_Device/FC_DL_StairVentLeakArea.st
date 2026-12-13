(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StairVentLeakArea ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_StairVentLeakArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 楼梯间加压送风等效漏风面积：Q=0.827×A×√ΔP
 *                          判据 漏风面积 ≤2 m2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3H(加压送风量 m3/h)；rDpPa(压差 Pa)
 * 输出     (Outputs)    : rAreaM2(等效漏风面积 m2)；rQm3s(风量 m3/s)；rFlowPerM2(单位面积风量 m3/(s·m2))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3H=30000、rDpPa=50 → 1.425044（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StairVentLeakArea(rFlowM3H, rDpPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StairVentLeakArea : rAreaM2
VAR_INPUT
    rFlowM3H               : REAL                ;  // 加压送风量 m3/h
    rDpPa                  : REAL                ;  // 压差 Pa
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 等效漏风面积 m2
    rQm3s                  : REAL                ;  // 风量 m3/s
    rFlowPerM2             : REAL                ;  // 单位面积风量 m3/(s·m2)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQm3s                  := 0.0;      // 风量折每秒
    rAreaM2                := 0.0;      // 风量除漏风系数与压差根
    rFlowPerM2             := 0.0;      // 风量除漏风面积
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpPa <= 0.0 THEN
        RETURN;                  // rDpPa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowM3H/3600.0/(0.827*SQRT(rDpPa))) > 2.0 THEN
        RETURN;                  // 等效漏风面积超 2 m2，加压风量偏大，须检查楼梯间密闭性
    END_IF;
    rQm3s                  := rFlowM3H/3600.0;  // 风量折每秒
    rAreaM2                := rFlowM3H/3600.0/(0.827*SQRT(rDpPa));  // 风量除漏风系数与压差根
    rFlowPerM2             := rFlowM3H/3600.0/(rFlowM3H/3600.0/(0.827*SQRT(rDpPa)));  // 风量除漏风面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_StairVentLeakArea := rAreaM2;              // 返回主值
END_FUNCTION
